require_relative "lib/snails/rugaroo"

Gem::Specification.new do |s|
  s.name = "snails-rugaroo"
  s.version = Snails::Rugaroo::VERSION
  s.authors = ["JT Archie"]
  s.summary = "Compile a Snails app to one Go binary with rugaroo, or run it on MRI"
  s.description = "Builds a Snails (snails-rb.org) app with rugaroo instead of Spinel: tep's server is replaced by WEBrick " \
                  "(Go's net/http under rugaroo), Spinel's ffi_* declarations are rewritten to the ffi gem's spelling, and " \
                  "the .rbs corrections rugaroo needs are added. The app itself is not changed."
  s.homepage = "https://github.com/rugaroo-ruby/snails-rugaroo"
  s.license = "MIT"
  s.required_ruby_version = ">= 3.4"
  s.files = Dir["lib/**/*.rb", "data/**/*", "exe/*", "README.md", "LICENSE"]
  s.bindir = "exe"
  s.executables = ["snails-rugaroo"]
  s.add_dependency "ffi", ">= 1.16"
  s.add_dependency "webrick", ">= 1.8"
end
