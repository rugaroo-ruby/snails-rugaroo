# The rugaroo entry for a Snails app: Tep::APP served on WEBrick (Go's net/http under rugaroo). Serves only when given a port, so rugaroo's build-time boot run just loads.
require "spinel/ffi" # MRI: this gem's shim (RUBYLIB); rugaroo reads Spinel's ffi_* itself
require_relative "rugaroo_shim/tep_net"
$LOADED_FEATURES << File.expand_path("snails-core/tep/net.rb", __dir__)
require_relative "rugaroo_shim/tep_webrick"
require_relative "snails-core/boot"

port = ENV.fetch("PORT", "")
i = 0
while i < ARGV.length
  port = ARGV[i + 1].to_s if %w[-p --port].include?(ARGV[i])
  i += 2
end
if port.empty?
  puts "usage: PORT=3000 #{$PROGRAM_NAME}   (or -p 3000)"
else
  Tep::WEBrickServer.start_app(port.to_i)
end
