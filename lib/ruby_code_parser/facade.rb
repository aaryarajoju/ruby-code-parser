require_relative 'container'

class RubyCodeParser
  class Facade
    def initialize(
      parser: Container['parser'],
      semantic_builder: Container['semantic.builder'],
      detector_pipeline: Container['detector.pipeline'],
      analyzer: Container['analyzer'],
      reporter: Container['reporter']
    )
      @parser = parser
      @semantic_builder = semantic_builder
      @detector_pipeline = detector_pipeline
      @analyzer = analyzer
      @reporter = reporter
    end

    def run_analysis(paths)
      project_ast = parser.parse_paths(Array(paths))
      semantic_model = semantic_builder.build(project_ast)
      candidates = detector_pipeline.run(semantic_model)
      validated = analyzer.analyze(candidates, semantic_model)
      reporter.generate(validated)
      validated
    rescue ParserError => e
      warn "[Facade] Parsing failed: #{e.message}"
      []
    rescue StandardError => e
      warn "[Facade] Analysis failed: #{e.message}"
      warn e.backtrace.first(5).join("\n")
      []
    end

    private

    attr_reader :parser, :semantic_builder, :detector_pipeline, :analyzer, :reporter
  end
end
