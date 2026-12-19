# frozen_string_literal: true

module Raccfmt
  module Rules
    class BraceNewlineRule < BaseRule
      def apply(ast)
        style = @rule_config["style"] || "same_line"
        space_before = @rule_config["space_before"] != false

        indent = @config.rule_config("indent")
        indent_unit = (indent["style"] == "tabs" ? "\t" : " ") * indent.fetch("size", 2)
        separator = style == "new_line" ? "\n#{indent_unit}" : (space_before ? " " : "")
        process_node(ast, separator)
      end

      private

      def process_node(node, separator)
        case node.type
        when :root
          node.children.each { |child| process_node(child, separator) }
        when :rule
          node.actions.each { |action| action.separator = separator }
        end
        node
      end
    end
  end
end
