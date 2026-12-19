# frozen_string_literal: true

require "ripper"
require_relative "ast/node"
require_relative "ast/rule_node"
require_relative "ast/action_node"

module Raccfmt
  class Parser
    GRAMMAR_TOKEN = /'(?:\\.|[^'\\])*'|"(?:\\.|[^"\\])*"|\/\*.*?\*\/|[{}|;]/

    def parse(content)
      ast = AST::Node.new(:root)
      current_rule = nil
      lines = content.lines
      index = 0
      in_rule_section = false
      in_footer = false

      while index < lines.size
        line = lines[index]
        index += 1
        stripped = line.strip

        if stripped.start_with?("----")
          in_footer = true
          ast.add_child(AST::Node.new(:footer, line))
        elsif stripped.empty?
          ast.add_child(AST::Node.new(:empty_line, line))
        elsif in_footer
          ast.add_child(AST::Node.new(:other, line))
        elsif stripped.start_with?("#")
          ast.add_child(AST::Node.new(:comment, line))
        elsif stripped == "rule"
          in_rule_section = true
          ast.add_child(AST::Node.new(:other, line))
        elsif stripped == "end"
          current_rule = nil
          ast.add_child(AST::Node.new(:other, line))
        elsif (definition = /\A\s*(\w+)[ \t]*:[ \t]*(.*)/.match(line))
          current_rule = AST::RuleNode.new(definition[1], in_rule_section: in_rule_section)
          ast.add_child(current_rule)
          current_rule, index = parse_productions(current_rule, definition[2], lines, index)
        elsif current_rule
          current_rule, index = parse_productions(current_rule, line, lines, index)
        else
          ast.add_child(AST::Node.new(:other, line))
        end
      end

      ast
    end

    private

    def parse_productions(rule, text, lines, index)
      offset = 0
      while (token = GRAMMAR_TOKEN.match(text, offset))
        case token[0]
        when "{"
          add_production(rule, text[0...token.begin(0)])
          action, text, index = read_action(text[token.begin(0)..], lines, index)
          rule.add_production("") if rule.productions.empty?
          rule.add_action(AST::ActionNode.new(action))
          offset = 0
        when "|"
          add_production(rule, text[0...token.begin(0)])
          text = text[token.begin(0)..]
          offset = 1
        when ";"
          add_production(rule, text[0...token.begin(0)])
          return [nil, index]
        else
          offset = token.end(0)
        end
      end

      add_production(rule, text)
      [rule, index]
    end

    def add_production(rule, text)
      stripped = text.strip
      rule.add_production(stripped) unless stripped.empty?
    end

    def read_action(text, lines, index)
      action_lines = ["#{text.chomp}\n"]
      loop do
        if (position = closing_brace(action_lines))
          row, column = position
          closing_line = action_lines.fetch(row - 1)
          action = action_lines.take(row - 1).join + closing_line.byteslice(0, column + 1)
          rest = closing_line.byteslice(column + 1..)
          return [action, rest, index]
        end

        raise ParseError, "Unclosed Ruby action" if index == lines.size

        action_lines << lines[index]
        index += 1
      end
    end

    def closing_brace(lines)
      depth = 0
      Ripper.lex(lines.join).each do |position, event, _token, _state|
        case event
        when :on_lbrace, :on_tlambeg then depth += 1
        when :on_rbrace
          depth -= 1
          return position if depth.zero?
        end
      end
      nil
    end
  end
end
