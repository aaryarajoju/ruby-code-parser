require 'syntax_tree'
require_relative '../support/text_metrics'

class RubyCodeParser
  module Visitors
    class SemanticEnrichmentVisitor < SyntaxTree::Visitor
      def initialize(file_path:, source:, type_strategy:)
        @file_path = file_path
        @source = source
        @type_strategy = type_strategy
        @class_index = {}
        @namespace_stack = []
        @class_stack = []
      end

      def result
        @class_index
      end

      def visit_class(node)
        with_scoped_entity(node, :class) { super }
      end

      def visit_module(node)
        with_scoped_entity(node, :module) { super }
      end

      def visit_def(node)
        return super if @class_stack.empty?

        method_info = build_method_info(node, class_method: class_method?(node))
        @class_stack.last.register_method(method_info)
        super
      end

      def visit_defs(node)
        return super if @class_stack.empty?

        method_info = build_method_info(node, class_method: true)
        @class_stack.last.register_method(method_info)
        super
      end

      private

      def with_scoped_entity(node, type)
        qualified_name = qualify_name(constant_name(node.constant))
        range = {
          start_line: node.location.start_line,
          end_line: node.location.end_line
        }
        class_info = ClassInfo.new(
          name: qualified_name,
          file_path: @file_path,
          type: type,
          superclass: superclass_name(node),
          range: range,
          source: source_for(node)
        )

        @class_index[qualified_name] = class_info
        @namespace_stack.push(qualified_name)
        @class_stack.push(class_info)

        yield
      ensure
        @class_stack.pop
        @namespace_stack.pop
      end

      def build_method_info(node, class_method:)
        class_method = class_method.nil? ? class_method?(node) : class_method
        body_source = source_for(node)
        signature = RubyCodeParser::Support::TextMetrics.method_signature(body_source)
        call_chains = RubyCodeParser::Support::TextMetrics.call_chain_lengths(body_source)
        instantiations = RubyCodeParser::Support::TextMetrics.instantiations(body_source)
        instance_variables = RubyCodeParser::Support::TextMetrics.instance_variables(body_source)

        MethodInfo.new(
          name: node.name.value,
          class_method: class_method,
          visibility: :public,
          line: node.location.start_line,
          signature: signature,
          body_source: body_source,
          call_chain_lengths: call_chains,
          instantiations: instantiations,
          instance_variables: instance_variables,
          inferred_type: @type_strategy.infer_type(node)
        )
      end

      def qualify_name(name)
        return name if @namespace_stack.empty?
        return name if name.include?('::')

        (@namespace_stack + [name]).join('::')
      end

      def constant_name(node)
        case node
        when SyntaxTree::ConstPathRef
          "#{constant_name(node.parent)}::#{node.constant.value}"
        when SyntaxTree::ConstRef
          node.constant.value
        when SyntaxTree::VarRef
          node.value.value
        when SyntaxTree::Const
          node.value
        else
          'AnonymousClass'
        end
      end

      def superclass_name(node)
        return nil unless node.respond_to?(:superclass) && node.superclass

        constant_name(node.superclass)
      rescue NoMethodError
        nil
      end

      def class_method?(node)
        return false unless node.respond_to?(:target)

        target = node.target
        return false unless target.respond_to?(:value) && target.value.respond_to?(:value)

        target.value.value == 'self'
      rescue NoMethodError
        false
      end

      def source_for(node)
        start_char = node.location.start_char
        end_char = node.location.end_char
        @source[start_char...end_char] || ''
      rescue StandardError
        ''
      end
    end
  end
end
