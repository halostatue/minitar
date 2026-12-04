require "minitest_helper"

class TestPaxSupport < Minitest::Test
  def test_pax_header_size_extraction_in_reader
    pax_content = "16 size=1048576\n28 mtime=1749098832.3200000\n"
    tar_data = create_pax_with_file_headers(pax_content, "./PaxHeaders.X/large_file.mov", "large_file.mov", 1048576, 0)

    entries = read_tar_entries(tar_data)
    assert_equal 1, entries.size

    entry = entries.first
    assert_equal "large_file.mov", entry.name
    assert_equal 1048576, entry.size  # Size from PAX header
  end

  def test_pax_header_without_size_uses_header_size
    pax_content = "28 mtime=1749098832.3200000\n"
    tar_data = create_pax_with_file_headers(pax_content, "./PaxHeaders.X/normal_file.txt", "normal_file.txt", 12345, 12345)

    entries = read_tar_entries(tar_data)
    assert_equal 1, entries.size

    entry = entries.first
    assert_equal "normal_file.txt", entry.name
    assert_equal 12345, entry.size  # Original header size preserved
  end

  def test_pax_header_takes_precedence_over_posix_header_size
    pax_content = "16 size=1048576\n28 mtime=1749098832.3200000\n"
    tar_data = create_pax_with_file_headers(pax_content, "./PaxHeaders.X/precedence_file.txt", "precedence_file.txt", 12345, 12345)

    entries = read_tar_entries(tar_data)
    assert_equal 1, entries.size

    entry = entries.first
    assert_equal "precedence_file.txt", entry.name
    assert_equal 1048576, entry.size  # PAX size takes precedence over POSIX size (12345)
  end

  def test_pax_size_extraction_logic
    pax_header_with_size = Minitar::PaxHeader.new(size: "1048576", mtime: "1749098832.3200000")
    assert_equal 1048576, pax_header_with_size.size

    pax_header_without_size = Minitar::PaxHeader.new(mtime: "1749098832.3200000")
    assert_nil pax_header_without_size.size
  end

  def test_global_pax_header_alone_is_skipped
    assert_both_entries_read build_pax_tar([], file_size: 5)
  end

  def test_global_pax_header_before_extended_header_is_skipped
    assert_both_entries_read build_pax_tar(["10 size=5\n"])
  end

  # The last extended header applies; the earlier one is discarded (GNU tar and bsdtar
  # behave the same way).
  def test_consecutive_extended_headers_last_one_applies
    assert_both_entries_read build_pax_tar(["11 mtime=1\n", "10 size=5\n"], global: false)
  end

  def test_consecutive_extended_headers_last_one_applies_after_global_header
    assert_both_entries_read build_pax_tar(["11 mtime=1\n", "10 size=5\n"])
  end

  # The size in the earlier extended header is discarded, so the entry is read as empty
  # (its own header says 0) and the entry data is then parsed as a header.
  def test_consecutive_extended_headers_earlier_size_is_not_merged
    assert_earlier_size_discarded build_pax_tar(["10 size=5\n", "11 mtime=1\n"], global: false)
  end

  def test_consecutive_extended_headers_earlier_size_is_not_merged_after_global_header
    assert_earlier_size_discarded build_pax_tar(["10 size=5\n", "11 mtime=1\n"])
  end

  # A PAX size that is not a decimal integer must fail before any entry is yielded; the
  # old behaviour silently coerced it with String#to_i (Infinity => 0, 1e10 => 1).
  def test_invalid_pax_size_raises_before_yielding_entry
    ["Infinity", "NaN", "abc", "", "1e10", "-5"].each do |value|
      tar_data = build_pax_tar([Minitar::PaxHeader.new("size" => value).to_s], global: false, file_size: 5)
      seen = []

      assert_raises(Minitar::InvalidTarStream, "size=#{value.inspect}") do
        Minitar::Reader.open(StringIO.new(tar_data)) { |reader| reader.each { |entry| seen << entry.name } }
      end

      assert_empty seen, "size=#{value.inspect}"
    end
  end

  # The header that follows PAX headers gets the same validation as any other header.
  def test_invalid_header_after_pax_header_raises_before_yielding_entry
    pax_prefixes.each do |label, pax_blocks|
      invalid_magic = build_tar_file_header("evil.txt", "", 0o644, 0).dup.tap { |header|
        magic = __fields["magic"]
        header[magic.offset, magic.length] = "bogus\0"
      }

      assert_invalid_before_yield [pax_blocks, invalid_magic, "\0" * 1024].join, "#{label}: invalid magic"
    end
  end

  def test_negative_size_after_pax_header_raises_before_yielding_entry
    pax_prefixes.each do |label, pax_blocks|
      assert_invalid_before_yield [pax_blocks, build_negative_size_file_header, "\0" * 1024].join,
        "#{label}: negative size"
    end
  end

  # A global header's body is skipped, not read into memory. On a non-seekable stream it
  # is read in bounded chunks.
  def test_global_pax_header_body_is_skipped_in_bounded_reads
    tar_data = build_large_global_tar(1024 * 1024)

    seekable = Minitar::Reader.open(StringIO.new(tar_data)) { |reader|
      reader.map { |entry| [entry.name, entry.read] }
    }
    assert_equal [["one.txt", "hello"]], seekable

    io = NonSeekableReader.new(tar_data)
    streamed = Minitar::Reader.open(io) { |reader| reader.map { |entry| [entry.name, entry.read] } }
    assert_equal [["one.txt", "hello"]], streamed
    assert_operator io.largest_read, :<=, 4096
  end

  def test_truncated_global_pax_header_raises_unexpected_eof
    tar_data = build_large_global_tar(1024 * 1024)[0, 512 + 4096]

    [StringIO.new(tar_data), NonSeekableReader.new(tar_data)].each do |io|
      assert_raises(Minitar::UnexpectedEOF, io.class.name) do
        Minitar::Reader.open(io) { |reader| reader.each { nil } }
      end
    end
  end

  private

  # Wraps a string as a read-only stream without seek support, recording the largest
  # single read request.
  class NonSeekableReader
    attr_reader :largest_read

    def initialize(data)
      @io = StringIO.new(data)
      @largest_read = 0
    end

    def read(length = nil, *rest)
      @largest_read = [@largest_read, length.to_i].max
      @io.read(length, *rest)
    end

    def eof? = @io.eof?
  end

  # A global PAX header claiming a `body_size`-byte body (filled with PAX-like records)
  # followed by one 5-byte file.
  def build_large_global_tar(body_size)
    [
      build_tar_global_pax_header("pax_global_header", "", body_size),
      "x" * body_size,
      build_tar_file_header("one.txt", "", 0o644, 5),
      pad_block("hello"),
      "\0" * 1024
    ].join
  end

  def pax_prefixes
    mtime = "11 mtime=1\n"
    global = "18 comment=global\n"

    {
      "x" => [build_tar_pax_header("PaxHeaders.0/0", "", mtime.bytesize), pad_block(mtime)].join,
      "g" => [build_tar_global_pax_header("pax_global_header", "", global.bytesize), pad_block(global)].join
    }
  end

  # A file header whose size field is the base-256 encoding of -512.
  def build_negative_size_file_header
    size = ([0xff] * 10 + [0xfe, 0x00]).pack("C*")

    update_header_checksum(
      build_raw_header("0", asciiz("evil.txt", 100), asciiz("", 155), size, z(octal(0o644, 7)))
    )
  end

  def assert_invalid_before_yield(tar_data, message)
    seen = []

    assert_raises(Minitar::InvalidTarStream, message) do
      Minitar::Reader.open(StringIO.new(tar_data)) { |reader| reader.each { |entry| seen << entry.name } }
    end

    assert_empty seen, message
  end

  def assert_both_entries_read(tar_data)
    entries = Minitar::Reader.open(StringIO.new(tar_data)) { |reader|
      reader.map { |entry| [entry.name, entry.size, entry.read] }
    }

    assert_equal [["one.txt", 5, "hello"], ["two.txt", 3, "bye"]], entries
  end

  def assert_earlier_size_discarded(tar_data)
    seen = []

    assert_raises(Minitar::InvalidTarStream) do
      Minitar::Reader.open(StringIO.new(tar_data)) { |reader|
        reader.each { |entry| seen << [entry.name, entry.size] }
      }
    end

    assert_equal [["one.txt", 0]], seen
  end

  # Builds a tar with two files, `one.txt` ("hello") and `two.txt` ("bye"). When
  # +global+ is true, a global PAX header (`g`) comes first. One extended header (`x`)
  # per element of +extended_records+ follows (consecutive `x` headers when there is
  # more than one). The `one.txt` header declares +file_size+ (default 0), so unless it
  # is given, its real size can only come from a `size` record.
  def build_pax_tar(extended_records, global: true, file_size: 0)
    global_records = "18 comment=global\n"

    [
      (if global
         [
           build_tar_global_pax_header("pax_global_header", "", global_records.bytesize),
           pad_block(global_records)
         ]
       end),
      extended_records.each_with_index.flat_map { |records, i|
        [
          build_tar_pax_header("PaxHeaders.0/#{i}", "", records.bytesize),
          pad_block(records)
        ]
      },
      build_tar_file_header("one.txt", "", 0o644, file_size),
      pad_block("hello"),
      build_tar_file_header("two.txt", "", 0o644, 3),
      pad_block("bye"),
      "\0" * 1024
    ].flatten.compact.join
  end

  def pad_block(content) = content.ljust((content.bytesize / 512.0).ceil * 512, "\0")

  def read_tar_entries(tar_data)
    io = StringIO.new(tar_data)
    Minitar::Reader.open(io, &:to_a)
  end

  def create_pax_with_file_headers(pax_content, pax_name, file_name, file_size, posix_header_file_size)
    file_content = "x" * file_size
    padded_file_content = file_content.ljust((file_size / 512.0).ceil * 512, "\0")

    [
      build_tar_pax_header(pax_name, "", pax_content.bytesize),
      pax_content.ljust((pax_content.bytesize / 512.0).ceil * 512, "\0"),
      build_tar_file_header(file_name, "", 0o644, file_size),
      padded_file_content
    ].join
  end
end
