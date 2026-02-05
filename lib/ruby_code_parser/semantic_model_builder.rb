require_relative 'visitors/enricher_visitor'
require_relative 'support/text_metrics'

class RubyCodeParser
  class SemanticModelBuilder
    def initialize(type_strategy:)
      @type_strategy = type_strategy
    end

    def build(project_ast)
      class_index = {}

      project_ast.each_file do |file|
        visitor = RubyCodeParser::Visitors::SemanticEnrichmentVisitor.new(
          file_path: file.path,
          source: file.code,
          type_strategy: @type_strategy
        )

        file.ast.accept(visitor)

        visitor.result.each do |name, class_info|
          enrich_with_text_metrics!(class_info)
          class_index[name] = class_info
        end
      end

      SemanticModel.new(project_ast: project_ast, class_index: class_index)
    end

    private

    def enrich_with_text_metrics!(class_info)
      counts = RubyCodeParser::Support::TextMetrics.attr_macro_counts(class_info.source)
      class_info.attr_reader_count += counts[:attr_reader]
      class_info.attr_writer_count += counts[:attr_writer]
      class_info.attr_accessor_count += counts[:attr_accessor]

      class_info.record_includes(RubyCodeParser::Support::TextMetrics.included_modules(class_info.source))
      class_info.record_extends(RubyCodeParser::Support::TextMetrics.extended_modules(class_info.source))
    end
  end
end
