# frozen_string_literal: true

module Raccfmt
  module AST
    class RuleNode < Node
      attr_reader :name, :productions, :actions

      def initialize(name, in_rule_section: false)
        super(:rule, name)
        @name = name
        @in_rule_section = in_rule_section
        @productions = []
        @actions = []
        @actions_by_production = {}
        @colon_spacing = true
        @name_padding = 0
        @semicolon_indent = "  "
        @production_indent = "  " # Indentation for productions
      end

      def add_production(production)
        @productions << production
      end

      def add_action(action)
        @actions << action
        @actions_by_production[@productions.length - 1] = action
      end

      def to_s
        rule_indent = @in_rule_section ? @production_indent : ""
        padded_name = @name + (" " * @name_padding)
        colon = @colon_spacing ? " :" : ":"
        result = +"#{rule_indent}#{padded_name}#{colon}"

        @productions.each_with_index do |production, index|
          if index.zero?
            result << "\n#{@production_indent}#{production.strip}"
          elsif production.strip.start_with?("|")
            result << "\n#{@production_indent}#{production.strip}"
          else
            result << "\n#{@production_indent}| #{production.strip}"
          end

          action = @actions_by_production[index]
          result << action.to_s.chomp if action
        end

        result << "\n#{@semicolon_indent};\n"
      end
    end
  end
end
