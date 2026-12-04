# -*- encoding: utf-8 -*-
# stub: minitar 1.2.1 ruby lib

Gem::Specification.new do |s|
  s.name = "minitar".freeze
  s.version = "1.2.1".freeze

  s.required_rubygems_version = Gem::Requirement.new(">= 0".freeze) if s.respond_to? :required_rubygems_version=
  s.metadata = { "bug_tracker_uri" => "https://github.com/halostatue/minitar/issues", "changelog_uri" => "https://github.com/halostatue/minitar/blob/main/CHANGELOG.md", "documentation_uri" => "https://halostatue.github.io/minitar/", "rubygems_mfa_required" => "true", "source_code_uri" => "https://github.com/halostatue/minitar" } if s.respond_to? :metadata=
  s.require_paths = ["lib".freeze]
  s.authors = ["Austin Ziegler".freeze]
  s.date = "1980-01-02"
  s.description = "The Minitar library is a pure-Ruby library that operates on POSIX tar(1) archive files.  Minitar (previously called Archive::Tar::Minitar) is based heavily on code originally written by Mauricio Julio Fern\u00E1ndez Pradier for the rpa-base project.  ==== To Install: ".freeze
  s.email = ["halostatue@gmail.com".freeze]
  s.extra_rdoc_files = ["AI_POLICY.md".freeze, "CHANGELOG.md".freeze, "CODE_OF_CONDUCT.md".freeze, "CONTRIBUTING.md".freeze, "CONTRIBUTORS.md".freeze, "LICENCE.md".freeze, "README.md".freeze, "SECURITY.md".freeze, "licences/bsdl.txt".freeze, "licences/dco.txt".freeze, "licences/ruby.txt".freeze]
  s.files = ["AI_POLICY.md".freeze, "CHANGELOG.md".freeze, "CODE_OF_CONDUCT.md".freeze, "CONTRIBUTING.md".freeze, "CONTRIBUTORS.md".freeze, "LICENCE.md".freeze, "Manifest.txt".freeze, "README.md".freeze, "Rakefile".freeze, "SECURITY.md".freeze, "lib/minitar.rb".freeze, "lib/minitar/input.rb".freeze, "lib/minitar/output.rb".freeze, "lib/minitar/pax_header.rb".freeze, "lib/minitar/posix_header.rb".freeze, "lib/minitar/reader.rb".freeze, "lib/minitar/version.rb".freeze, "lib/minitar/writer.rb".freeze, "licences/bsdl.txt".freeze, "licences/dco.txt".freeze, "licences/ruby.txt".freeze, "test/fixtures/issue_46.tar.gz".freeze, "test/fixtures/issue_62.tar.gz".freeze, "test/fixtures/tar_input.tgz".freeze, "test/fixtures/test_input_non_strict_octal.tgz".freeze, "test/fixtures/test_input_relative.tgz".freeze, "test/fixtures/test_input_space_octal.tgz".freeze, "test/fixtures/test_minitar.tar.gz".freeze, "test/minitest_helper.rb".freeze, "test/support/minitar_test_helpers.rb".freeze, "test/support/minitar_test_helpers/fixtures.rb".freeze, "test/support/minitar_test_helpers/header.rb".freeze, "test/support/minitar_test_helpers/tarball.rb".freeze, "test/test_filename_boundary_conditions.rb".freeze, "test/test_gnu_tar_compatibility.rb".freeze, "test/test_integration_pack_unpack_cycle.rb".freeze, "test/test_issue_46.rb".freeze, "test/test_issue_62.rb".freeze, "test/test_minitar.rb".freeze, "test/test_path_normalization.rb".freeze, "test/test_pax_header.rb".freeze, "test/test_pax_support.rb".freeze, "test/test_tar_header.rb".freeze, "test/test_tar_input.rb".freeze, "test/test_tar_output.rb".freeze, "test/test_tar_reader.rb".freeze, "test/test_tar_writer.rb".freeze, "test/test_windows_extraction.rb".freeze]
  s.homepage = "https://github.com/halostatue/minitar".freeze
  s.licenses = ["Ruby".freeze, "BSD-2-Clause".freeze]
  s.rdoc_options = ["--main".freeze, "README.md".freeze]
  s.required_ruby_version = Gem::Requirement.new(">= 3.1".freeze)
  s.rubygems_version = "4.0.20".freeze
  s.summary = "The Minitar library is a pure-Ruby library that operates on POSIX tar(1) archive files".freeze

  s.specification_version = 4

  s.add_development_dependency(%q<hoe>.freeze, ["~> 4.0".freeze])
  s.add_development_dependency(%q<hoe-halostatue>.freeze, ["~> 3.0".freeze])
  s.add_development_dependency(%q<irb>.freeze, ["~> 1.0".freeze])
  s.add_development_dependency(%q<minitest>.freeze, [">= 5.16".freeze, "< 7".freeze])
  s.add_development_dependency(%q<minitest-autotest>.freeze, ["~> 1.0".freeze])
  s.add_development_dependency(%q<minitest-focus>.freeze, ["~> 1.1".freeze])
  s.add_development_dependency(%q<rake>.freeze, [">= 10.0".freeze, "< 14".freeze])
  s.add_development_dependency(%q<rdoc>.freeze, [">= 0.0".freeze, "< 8".freeze])
  s.add_development_dependency(%q<simplecov>.freeze, [">= 0.22".freeze, "< 2".freeze])
  s.add_development_dependency(%q<simplecov-lcov>.freeze, ["~> 0.8".freeze])
  s.add_development_dependency(%q<standard>.freeze, ["~> 1.0".freeze])
  s.add_development_dependency(%q<standard-minitest>.freeze, ["~> 1.0".freeze])
  s.add_development_dependency(%q<standard-thread_safety>.freeze, ["~> 1.0".freeze])
end
