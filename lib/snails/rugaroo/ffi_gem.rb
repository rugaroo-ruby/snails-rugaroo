module Snails
  module Rugaroo
    # Rewrites Spinel's ffi_* declarations into the ffi gem's spelling, which MRI, Spinel and rugaroo all accept.
    module FFIGem
      TYPES = { "str" => "string", "binstr" => "string", "ptr" => "pointer" }.freeze

      # Spinel passes an Integer to :ptr (sqlite's SQLITE_TRANSIENT is -1) and the gem refuses one: a pointer-sized :long there.
      INT_POINTERS = {
        "attach_function :sqlite3_bind_text, [:pointer, :int, :string, :int, :pointer]" =>
          "attach_function :sqlite3_bind_text, [:pointer, :int, :string, :int, :long]"
      }.freeze

      module_function

      def type(name) = TYPES.fetch(name, name)

      def types(list) = list.gsub(/:(\w+)/) { ":#{type(Regexp.last_match(1))}" }

      def rewrite(src)
        return src unless src.match?(/^\s*ffi_(func|lib|const|callback|buffer|read_)/)

        out = src
              .gsub(/^(\s*)ffi_lib (.+)$/) { "#{Regexp.last_match(1)}extend FFI::Library\n#{Regexp.last_match(1)}ffi_lib #{Regexp.last_match(2)}" }
              .gsub(/^(\s*)ffi_func (:\w+),\s*(\[[^\]]*\]),\s*:(\w+)/) do
                "#{Regexp.last_match(1)}attach_function #{Regexp.last_match(2)}, #{types(Regexp.last_match(3))}, :#{type(Regexp.last_match(4))}"
              end
              .gsub(/^(\s*)ffi_callback (:\w+),\s*(\[[^\]]*\]),\s*:(\w+)/) do
                "#{Regexp.last_match(1)}callback #{Regexp.last_match(2)}, #{types(Regexp.last_match(3))}, :#{type(Regexp.last_match(4))}"
              end
              .gsub(/^(\s*)ffi_const :(\w+),\s*(.+)$/) { "#{Regexp.last_match(1)}#{Regexp.last_match(2)} = #{Regexp.last_match(3)}" }
              .gsub(/^(\s*)ffi_buffer :(\w+),\s*(\d+)$/) do
                ind, name, size = Regexp.last_match.captures
                "#{ind}#{name.upcase}_BUF = FFI::MemoryPointer.new(#{size})\n#{ind}def self.#{name} = #{name.upcase}_BUF"
              end
              .gsub(/^(\s*)ffi_read_ptr :(\w+),\s*(\d+)$/) { "#{Regexp.last_match(1)}def self.#{Regexp.last_match(2)}(buf) = buf.get_pointer(#{Regexp.last_match(3)})" }
        INT_POINTERS.each { |from, to| out = out.sub(from, to) }
        "require \"ffi\"\n#{out}"
      end
    end
  end
end
