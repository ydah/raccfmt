# frozen_string_literal: true

module Raccfmt
  module Rules
    class EmptyLineRule < BaseRule
      def apply(ast)
        return ast unless ast.type == :root

        nodes = []
        found_rule = false

        ast.children.each do |node|
          previous = nodes.last
          if node.is_a?(AST::RuleNode)
            option = found_rule ? "between_rules" : "after_header"
            if @rule_config[option] && previous && previous.type != :empty_line &&
                (!found_rule || previous.is_a?(AST::RuleNode))
              nodes << create_empty_line_node
            end
            found_rule = true
          elsif node.type == :footer && previous && previous.type != :empty_line && @rule_config["before_footer"]
            nodes << create_empty_line_node
          end

          nodes << node
        end

        ast.instance_variable_set(:@children, nodes)
        ast
      end

      private

      def create_empty_line_node
        AST::Node.new(:empty_line, "\n")
      end
    end
  end
end
