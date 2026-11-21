require "minitest/autorun"
require_relative "../lib/snails/rugaroo/ffi_gem"

class FFIGemTest < Minitest::Test
  SRC = <<~RUBY.freeze
    module SQL
      ffi_lib "sqlite3"
      ffi_const :OK, 0
      ffi_callback :busy, [:ptr, :int], :int
      ffi_func :sqlite3_open, [:str, :ptr], :int
      ffi_func :sqlite3_step, [:ptr], :int, blocking: true
      ffi_func :sqlite3_bind_text, [:ptr, :int, :str, :int, :ptr], :int
      ffi_buffer :db_out, 8
      ffi_read_ptr :read_ptr, 0
    end
  RUBY

  def test_rewrite
    assert_equal <<~RUBY, Snails::Rugaroo::FFIGem.rewrite(SRC)
      require "ffi"
      module SQL
        extend FFI::Library
        ffi_lib "sqlite3"
        OK = 0
        callback :busy, [:pointer, :int], :int
        attach_function :sqlite3_open, [:string, :pointer], :int
        attach_function :sqlite3_step, [:pointer], :int, blocking: true
        attach_function :sqlite3_bind_text, [:pointer, :int, :string, :int, :long], :int
        DB_OUT_BUF = FFI::MemoryPointer.new(8)
        def self.db_out = DB_OUT_BUF
        def self.read_ptr(buf) = buf.get_pointer(0)
      end
    RUBY
  end

  def test_leaves_other_files_alone
    assert_equal "puts 1\n", Snails::Rugaroo::FFIGem.rewrite("puts 1\n")
  end

  def test_runs_on_mri
    mod = Module.new
    mod.module_eval(Snails::Rugaroo::FFIGem.rewrite(<<~RUBY))
      ffi_lib FFI::Library::LIBC
      ffi_func :strlen, [:str], :size_t
    RUBY
    assert_equal 5, mod.strlen("hello")
  end
end
