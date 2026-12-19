# frozen_string_literal: true

module Raccfmt
  module AST
    class ActionNode < Node
      def initialize(content)
        super(:action, content)
      end

      attr_writer :separator

      def to_s
        @separator ? @separator + @value.lstrip : "\n#{@value}"
      end
    end
  end
end
