require "fileutils"
require "tmpdir"
require_relative "rugaroo/ffi_gem"

module Snails
  # Works on a copy, so the app and its snails-core stay exactly what Spinel builds.
  module Rugaroo
    VERSION = "0.1.0".freeze
    DATA = File.expand_path("../../data", __dir__)
    SKIP = %w[.git build tmp storage log .spinel].freeze
    ENTRY = "rugaroo_main.rb".freeze

    # Fixes to snails-core that MRI needs; each is a no-op once upstream has it.
    CORE_FIXES = [
      ["snails/form.rb", "fields.equal?(Form::FIELDS)", "fields.equal?(FIELDS)"] # private_constant read through a scope
    ].freeze

    module_function

    # A runnable copy of app in dir: snails-core fixed for MRI, FFI in the gem's spelling, tep served by WEBrick.
    def prepare(app, dir)
      raise ArgumentError, "#{app} is not a Snails app (no snails-core/boot.rb)" unless File.exist?(File.join(app, "snails-core/boot.rb"))

      FileUtils.rm_rf(dir)
      FileUtils.mkdir_p(dir)
      (Dir.children(app) - SKIP).each { |f| FileUtils.cp_r(File.join(app, f), dir) }
      core = File.join(dir, "snails-core")
      CORE_FIXES.each do |file, from, to|
        path = File.join(core, file)
        File.write(path, File.read(path).sub(from, to)) if File.exist?(path)
      end
      Dir[File.join(core, "database/*.rb")].each { |f| File.write(f, FFIGem.rewrite(File.read(f))) }
      FileUtils.cp_r(File.join(DATA, "shim"), File.join(dir, "rugaroo_shim"))
      FileUtils.mkdir_p(File.join(dir, "sig"))
      FileUtils.cp(Dir[File.join(DATA, "sig/*.rbs")], File.join(dir, "sig"))
      FileUtils.cp(File.join(DATA, ENTRY), dir)
      dir
    end

    def app_name(app)
      pins = File.join(app, "pins.toml")
      name = File.exist?(pins) && File.read(pins)[/^APP_NAME="([^"]+)"/, 1]
      name || File.basename(app)
    end

    def build(app, out, rugaroo: "rugaroo", work: File.join(app, "tmp/rugaroo"))
      prepare(app, work)
      Dir.chdir(work) do
        system(rugaroo, "build", "-gem", "snails-core", "-gem", "app", "-gem", "gen", "-o", out, ENTRY, exception: true)
      end
      out
    end

    def run_mri(app, args, work: File.join(app, "tmp/rugaroo"))
      prepare(app, work)
      Dir.chdir(work) { exec("ruby", ENTRY, *args) }
    end
  end
end
