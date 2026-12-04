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

  private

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
