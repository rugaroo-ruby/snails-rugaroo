require "minitest/autorun"
require_relative "../lib/spinel/ffi"

module SpinelFFITestLibC
  ffi_func :strlen, [:str], :size_t # no ffi_lib: libc, as Spinel links it
  ffi_const :ANSWER, 42
  ffi_buffer :scratch, 8
  ffi_read_i32 :read_i32, 0
  ffi_write_i32 :write_i32, 0
end

class SpinelFFITest < Minitest::Test
  def test_forms
    assert_equal 5, SpinelFFITestLibC.strlen("hello")
    assert_equal 42, SpinelFFITestLibC::ANSWER
    assert_equal 7, SpinelFFITestLibC.write_i32(SpinelFFITestLibC.scratch, 7)
    assert_equal 7, SpinelFFITestLibC.read_i32(SpinelFFITestLibC.scratch)
  end
end
