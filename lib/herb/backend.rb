# frozen_string_literal: true

module Herb
  # What a backend defines, declared in Ruby so that it can be read without reading C.
  #
  # Herb ships one backend, its C extension, which reopens this module and defines each method for
  # real, and `NAME`. `HERB_BACKEND=<name>` makes Herb require `herb/backends/<name>` from another
  # gem instead, which does the same in Ruby.
  #
  # A method the backend leaves out says so, instead of the `NoMethodError` a missing definition
  # would raise:
  #
  #     Herb::Backend.leak_check(source)
  #     #=> NotImplementedError: Herb::Backend.leak_check is not implemented by the other backend
  #
  # The public API is `Herb.parse` and its neighbours, which are Ruby and live in `lib/herb.rb`.
  # This is only the seam they call through.
  #
  module Backend
    # @rbs!
    #   # The backend that loaded, like `"native"`. The backend defines it: the C extension in `Init_herb`,
    #   # or another gem in its `herb/backends/<name>.rb`.
    #   NAME: String

    module Unavailable
      #: (String, **untyped) -> Herb::ParseResult
      def parse(_source, **_options)
        unavailable(__method__)
      end

      #: (String, **untyped) -> Herb::LexResult
      def lex(_source, **_options)
        unavailable(__method__)
      end

      #: (String, **untyped) -> String
      def extract_ruby(_source, **_options)
        unavailable(__method__)
      end

      #: (String) -> String
      def extract_html(_source)
        unavailable(__method__)
      end

      #: (String, String, **untyped) -> Herb::Diff::Result
      def diff(_old_source, _new_source, **_options)
        unavailable(__method__)
      end

      #: (**untyped) -> untyped
      def arena_stats(**_options)
        unavailable(__method__)
      end

      #: (String) -> untyped
      def leak_check(_source)
        unavailable(__method__)
      end

      #: () -> Array[String]
      def default_erb_openings
        unavailable(__method__)
      end

      #: () -> String
      def version
        unavailable(__method__)
      end

      private

      #: (Symbol?) -> bot
      def unavailable(name)
        raise NotImplementedError, "Herb::Backend.#{name} is not implemented by the #{NAME} backend"
      end
    end

    extend Unavailable
  end
end
