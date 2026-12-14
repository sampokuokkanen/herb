# frozen_string_literal: true

require_relative "test_helper"
require "fileutils"
require "open3"
require "tmpdir"

class BackendTest < Minitest::Spec
  LIB = File.expand_path("../lib", __dir__)

  # Requires herb in a new Ruby, without lib on the load path unless given, then runs `script`.
  def run_herb(script = "print Herb::Backend::NAME", herb_backend: nil, load_path: [])
    env = { "RUBYOPT" => nil, "RUBYLIB" => nil, "HERB_BACKEND" => herb_backend }
    options = ["--disable-gems", *load_path.flat_map { |path| ["-I", path] }]

    Open3.capture2e(env, RbConfig.ruby, *options, "-e", "require_relative #{File.join(LIB, "herb").inspect}; #{script}")
  end

  # Runs `script` with HERB_BACKEND=`name`, and `herb/backends/<name>.rb` holding `backend` on the load path.
  def run_with_backend(name, backend, script)
    Dir.mktmpdir do |dir|
      FileUtils.mkdir_p(File.join(dir, "herb", "backends"))
      File.write(File.join(dir, "herb", "backends", "#{name}.rb"), backend)

      run_herb(script, herb_backend: name, load_path: [LIB, dir])
    end
  end

  test "herb loads its native backend without lib on the load path" do
    output, status = run_herb("print Herb::Backend::NAME, ' ', Herb.parse('<p>').class")

    assert status.success?, output
    assert_equal "native Herb::ParseResult", output
  end

  test "the native backend defines NAME, frozen" do
    assert_equal "native", Herb::Backend::NAME
    assert_predicate Herb::Backend::NAME, :frozen?
  end

  test "HERB_BACKEND picks the backend, whatever its case" do
    output, status = run_herb(herb_backend: "NATIVE")

    assert status.success?, output
    assert_equal "native", output
  end

  test "a gem adds a backend by shipping herb/backends/<name>.rb, which can require herb" do
    backend = <<~RUBY
      require "herb"

      module Herb
        module Backend
          NAME = "upcase"

          def self.extract_html(source) = source.upcase
        end
      end
    RUBY

    output, status = run_with_backend("upcase", backend, <<~RUBY)
      print Herb.extract_html("<p>hi</p>")

      begin
        Herb.parse("")
      rescue NotImplementedError => e
        print " ", e.message
      end
    RUBY

    assert status.success?, output
    assert_equal "<P>HI</P> Herb::Backend.parse is not implemented by the upcase backend", output
  end

  test "a backend that doesn't set NAME fails at require" do
    output, status = run_with_backend("nameless", 'require "herb"', "")

    refute status.success?
    assert_includes output, "herb/backends/nameless didn't set Herb::Backend::NAME"
  end

  test "a HERB_BACKEND nothing provides fails at require" do
    output, status = run_herb(herb_backend: "nope")

    refute status.success?
    assert_includes output, "No Herb backend named nope is installed: no gem provides herb/backends/nope."
  end

  test "a misspelled HERB_BACKEND fails before anything is required" do
    output, status = run_herb(herb_backend: "../../etc/passwd")

    refute status.success?
    assert_includes output, 'Invalid HERB_BACKEND: "../../etc/passwd"'
  end

  test "a backend whose own dependency is missing raises that LoadError, not a missing backend" do
    output, status = run_with_backend("broken", 'require "herb_missing_dependency"', "")

    refute status.success?
    assert_includes output, "herb_missing_dependency"
    refute_includes output, "No Herb backend named"
  end

  test "a method the backend leaves out raises NotImplementedError naming the backend" do
    error = assert_raises(NotImplementedError) { Module.new.extend(Herb::Backend::Unavailable).parse("") }

    assert_equal "Herb::Backend.parse is not implemented by the #{Herb::Backend::NAME} backend", error.message
  end
end
