require 'syntax_tree'

class RubyCodeParser
  # SemanticModelBuilder extracts rich semantic information from Ruby AST
  #
  # It walks the AST and builds ClassInfo and MethodInfo objects that
  # contain all the metadata needed for design principle detection.
  class SemanticModelBuilder
    attr_reader :classes, :file_path, :source

    def initialize(type_strategy: nil)
      @type_strategy = type_strategy
      @classes = []
      @current_class = nil
      @current_method = nil
      @current_visibility = :public
    end

    # Build semantic model from source code
    # @param source [String] Ruby source code
    # @param file_path [String] Path to the file (for reporting)
    # @return [Array<ClassInfo>] Array of class information
    def build(source, file_path: nil)
      @source = source
      @file_path = file_path
      @classes = []
      @source_lines = source.lines

      ast = SyntaxTree.parse(source)
      visit(ast)

      @classes
    rescue SyntaxTree::Parser::ParseError => e
      puts "[SemanticModelBuilder] Parse error in #{file_path}: #{e.message}"
      []
    end

    private

    def visit(node)
      return unless node

      case node
      when SyntaxTree::ClassDeclaration
        visit_class(node)
      when SyntaxTree::ModuleDeclaration
        visit_module(node)
      when SyntaxTree::DefNode
        visit_def_node(node)
      when SyntaxTree::VCall, SyntaxTree::Command
        visit_visibility_modifier(node)
      else
        visit_children(node)
      end
    end

    def visit_children(node)
      return unless node.respond_to?(:child_nodes)
      node.child_nodes.each { |child| visit(child) }
    end

    def visit_class(node)
      class_name = extract_const_name(node.constant)
      parent_class = node.superclass ? extract_const_name(node.superclass) : nil

      start_line = node.location.start_line
      end_line = node.location.end_line

      class_info = ClassInfo.new(
        name: class_name,
        type: :class,
        file_path: @file_path,
        line_number: start_line,
        end_line: end_line,
        parent_class: parent_class,
        included_modules: [],
        extended_modules: [],
        methods: [],
        class_methods: [],
        instance_variables: Set.new,
        attr_readers: [],
        attr_writers: [],
        attr_accessors: [],
        instantiations: [],
        constants: []
      )

      old_class = @current_class
      old_visibility = @current_visibility
      @current_class = class_info
      @current_visibility = :public

      visit_children(node.bodystmt)

      # Extract module includes/extends and attr_* from body
      extract_class_body_info(node.bodystmt, class_info)

      @classes << class_info
      @current_class = old_class
      @current_visibility = old_visibility
    end

    def visit_module(node)
      module_name = extract_const_name(node.constant)
      start_line = node.location.start_line
      end_line = node.location.end_line

      class_info = ClassInfo.new(
        name: module_name,
        type: :module,
        file_path: @file_path,
        line_number: start_line,
        end_line: end_line,
        parent_class: nil,
        included_modules: [],
        extended_modules: [],
        methods: [],
        class_methods: [],
        instance_variables: Set.new,
        attr_readers: [],
        attr_writers: [],
        attr_accessors: [],
        instantiations: [],
        constants: []
      )

      old_class = @current_class
      old_visibility = @current_visibility
      @current_class = class_info
      @current_visibility = :public

      visit_children(node.bodystmt)
      extract_class_body_info(node.bodystmt, class_info)

      @classes << class_info
      @current_class = old_class
      @current_visibility = old_visibility
    end

    def visit_def_node(node)
      return unless @current_class

      method_name = node.name.value
      start_line = node.location.start_line
      end_line = node.location.end_line

      # Extract method body source first (needed for class method check)
      body_source = extract_source(start_line, end_line)

      # Check if this is a class method (def self.xxx)
      # In syntax_tree, class methods have a target (usually VarRef with "self")
      # Also check the source code as fallback
      is_class_method = (node.respond_to?(:target) && node.target != nil) ||
                        body_source.strip.start_with?("def self.")

      # Analyze method body
      analysis = analyze_method_body(node.bodystmt, body_source)

      method_info = MethodInfo.new(
        name: method_name,
        line_number: start_line,
        end_line: end_line,
        visibility: @current_visibility,
        is_class_method: is_class_method,
        parameters: extract_parameters(node.params),
        arity: count_arity(node.params),
        body_source: body_source,
        call_chains: analysis[:call_chains],
        method_calls: analysis[:method_calls],
        instantiations: analysis[:instantiations],
        instance_var_reads: analysis[:ivar_reads],
        instance_var_writes: analysis[:ivar_writes],
        local_var_count: analysis[:local_vars],
        external_calls: analysis[:external_calls],
        conditional_count: analysis[:conditionals],
        loop_count: analysis[:loops],
        rescue_count: analysis[:rescues],
        structural_hash: body_source.hash
      )

      if is_class_method
        @current_class.class_methods << method_info
      else
        @current_class.methods << method_info
        @current_class.instance_variables.merge(analysis[:ivar_reads] + analysis[:ivar_writes])
      end
    end

    def visit_visibility_modifier(node)
      name = case node
             when SyntaxTree::VCall then node.value.value
             when SyntaxTree::Command then node.message.value
             else return
             end

      case name
      when 'private'
        @current_visibility = :private
      when 'protected'
        @current_visibility = :protected
      when 'public'
        @current_visibility = :public
      end
    end

    def extract_class_body_info(bodystmt, class_info)
      return unless bodystmt

      scan_for_includes_and_attrs(bodystmt, class_info)
    end

    def scan_for_includes_and_attrs(node, class_info)
      return unless node

      case node
      when SyntaxTree::Command
        cmd_name = node.message.value
        case cmd_name
        when 'include'
          class_info.included_modules += extract_args(node.arguments)
        when 'extend'
          class_info.extended_modules += extract_args(node.arguments)
        when 'attr_reader'
          class_info.attr_readers += extract_symbol_args(node.arguments)
        when 'attr_writer'
          class_info.attr_writers += extract_symbol_args(node.arguments)
        when 'attr_accessor'
          class_info.attr_accessors += extract_symbol_args(node.arguments)
        end
      end

      node.child_nodes.each { |child| scan_for_includes_and_attrs(child, class_info) } if node.respond_to?(:child_nodes)
    end

    def analyze_method_body(bodystmt, source)
      result = {
        call_chains: [],
        method_calls: [],
        instantiations: [],
        ivar_reads: [],
        ivar_writes: [],
        local_vars: 0,
        external_calls: [],
        conditionals: 0,
        loops: 0,
        rescues: 0
      }

      return result unless bodystmt

      # Use regex-based analysis on source for reliability
      analyze_source_text(source, result)

      # Also walk AST for more precise analysis
      analyze_ast_node(bodystmt, result)

      result
    end

    def analyze_source_text(source, result)
      # Find method chains (e.g., user.account.settings)
      source.scan(/\b(\w+(?:\.\w+){2,})/) do |match|
        chain = match[0].split('.')
        # Filter out common non-chain patterns
        next if chain.first =~ /^[A-Z]/ && chain.length == 2 && chain.last == 'new'

        result[:call_chains] << CallChain.new(
          chain: chain,
          line_number: nil,
          source: match[0]
        )
      end

      # Find instantiations (ClassName.new)
      source.scan(/\b([A-Z][a-zA-Z0-9_]*(?:::[A-Z][a-zA-Z0-9_]*)*)\.new\b/) do |match|
        result[:instantiations] << match[0]
      end

      # Find instance variable reads
      source.scan(/@(\w+)(?!\s*=)/) do |match|
        result[:ivar_reads] << "@#{match[0]}"
      end

      # Find instance variable writes
      source.scan(/@(\w+)\s*=/) do |match|
        result[:ivar_writes] << "@#{match[0]}"
      end

      # Find external calls (object.method patterns that aren't self)
      source.scan(/\b(?!self\.)(\w+)\.(\w+)/) do |match|
        next if match[0] =~ /^[A-Z]/  # Skip class method calls
        result[:external_calls] << "#{match[0]}.#{match[1]}"
      end

      # Count conditionals
      result[:conditionals] = source.scan(/\b(if|unless|case|elsif)\b/).count

      # Count loops
      result[:loops] = source.scan(/\b(while|until|for|\.each|\.map|\.select|\.reject|\.find|\.any\?|\.all\?)\b/).count

      # Count rescues
      result[:rescues] = source.scan(/\brescue\b/).count
    end

    def analyze_ast_node(node, result)
      return unless node

      case node
      when SyntaxTree::CallNode
        if node.receiver
          result[:method_calls] << node.message.value
        end
      when SyntaxTree::IVar
        result[:ivar_reads] << node.value unless result[:ivar_reads].include?(node.value)
      when SyntaxTree::Assign
        if node.target.is_a?(SyntaxTree::IVar)
          result[:ivar_writes] << node.target.value unless result[:ivar_writes].include?(node.target.value)
        end
      end

      node.child_nodes.each { |child| analyze_ast_node(child, result) } if node.respond_to?(:child_nodes)
    end

    def extract_const_name(node)
      case node
      when SyntaxTree::Const
        node.value
      when SyntaxTree::ConstRef
        node.constant.value
      when SyntaxTree::ConstPathRef
        parts = []
        current = node
        while current.is_a?(SyntaxTree::ConstPathRef)
          parts.unshift(current.constant.value)
          current = current.parent
        end
        parts.unshift(extract_const_name(current)) if current
        parts.join('::')
      when SyntaxTree::VarRef
        node.value.value
      when SyntaxTree::TopConstRef
        "::#{node.constant.value}"
      else
        node.to_s
      end
    end

    def extract_parameters(params)
      return [] unless params

      names = []
      params.child_nodes.each do |param|
        case param
        when SyntaxTree::Ident
          names << param.value
        when SyntaxTree::ArgBlock, SyntaxTree::ArgsForward
          # Skip block args
        else
          names << param.to_s if param.respond_to?(:to_s)
        end
      end
      names.compact
    end

    def count_arity(params)
      return 0 unless params
      params.child_nodes.count { |p| !p.is_a?(SyntaxTree::ArgBlock) }
    end

    def extract_args(arguments)
      return [] unless arguments

      args = []
      arguments.child_nodes.each do |arg|
        case arg
        when SyntaxTree::Const, SyntaxTree::ConstRef
          args << extract_const_name(arg)
        when SyntaxTree::ConstPathRef
          args << extract_const_name(arg)
        end
      end
      args
    end

    def extract_symbol_args(arguments)
      return [] unless arguments

      args = []
      arguments.child_nodes.each do |arg|
        case arg
        when SyntaxTree::SymbolLiteral
          args << arg.value.value.to_s
        when SyntaxTree::DynaSymbol
          args << arg.parts.map(&:value).join
        end
      end
      args
    end

    def extract_source(start_line, end_line)
      return '' unless @source_lines

      @source_lines[(start_line - 1)..(end_line - 1)].join
    rescue
      ''
    end
  end
end
