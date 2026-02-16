class RubyCodeParser
  # Facade provides a simple interface to the analysis pipeline
  #
  # Pipeline stages:
  # 1. Parser: Ruby source -> AST
  # 2. SemanticModelBuilder: AST -> Rich ClassInfo/MethodInfo
  # 3. DetectorPipeline: ClassInfo -> ViolationCandidates
  # 4. Analyzer: Candidates -> ValidatedViolations
  class Facade
    attr_reader :parser, :semantic_builder, :detector_pipeline, :analyzer, :config

    def initialize(config: {})
      @config = default_config.merge(config)
      setup_components
    end

    # Run analysis on a file
    # @param file_path [String] Path to Ruby file
    # @return [Array<ValidatedViolation>] Detected and validated violations
    def run_analysis(file_path)
      return [] unless File.exist?(file_path)
      return [] unless file_path.end_with?('.rb')

      source = File.read(file_path)
      run_analysis_on_source(source, file_path: file_path)
    rescue => e
      log "[ERROR] Analysis failed for #{file_path}: #{e.message}"
      log e.backtrace.first(3).join("\n") if @config[:verbose]
      []
    end

    # Run analysis on source code directly
    # @param source [String] Ruby source code
    # @param file_path [String] Optional file path for reporting
    # @return [Array<ValidatedViolation>] Detected and validated violations
    def run_analysis_on_source(source, file_path: nil)
      # Stage 1: Parse (already done in SemanticModelBuilder)
      # Stage 2: Build semantic model
      classes = @semantic_builder.build(source, file_path: file_path)

      return [] if classes.empty?

      # Stage 3: Run detectors
      candidates = @detector_pipeline.run(classes, file_path: file_path)

      log "  Found #{candidates.count} candidates in #{file_path}" if @config[:verbose] && candidates.any?

      # Stage 4: Validate candidates
      validated = @analyzer.analyze(candidates)

      log "  Validated #{validated.count} violations" if @config[:verbose] && validated.any?

      validated
    rescue SyntaxTree::Parser::ParseError => e
      log "[WARN] Parse error in #{file_path}: #{e.message}"
      []
    rescue => e
      log "[ERROR] Analysis error: #{e.message}"
      log e.backtrace.first(3).join("\n") if @config[:verbose]
      []
    end

    private

    def default_config
      {
        verbose: false,
        min_confidence: 0.6,
        detectors: {
          srp: { enabled: true, max_methods: 7, max_instantiations: 5 },
          law_of_demeter: { enabled: true, max_chain: 3 },
          information_expert: { enabled: true, min_external_calls: 4 },
          overuse_class_methods: { enabled: true, min_class_methods: 4 }
        }
      }
    end

    def setup_components
      @parser = Parser.new
      @semantic_builder = SemanticModelBuilder.new

      # Build detectors
      detectors = build_detectors

      @detector_pipeline = DetectorPipeline.new(
        detectors: detectors,
        config: { verbose: @config[:verbose] }
      )

      # Build AI service (if LLM is enabled)
      ai_service = build_ai_service

      # Build validation strategies with AI service
      strategies = build_validation_strategies(ai_service)

      @analyzer = Analyzer.new(
        validation_strategies: strategies,
        llm_client: ai_service&.client,  # Pass LLM client for backward compatibility
        config: {
          min_confidence: @config[:min_confidence],
          use_llm: llm_enabled?,
          verbose: @config[:verbose]
        }
      )
    end

    def build_detectors
      detectors = []

      # SOLID Principles
      if detector_enabled?(:srp)
        detectors << Detectors::SRPDetector.new(
          config: @config.dig(:detectors, :srp) || {}
        )
      end

      if detector_enabled?(:ocp)
        detectors << Detectors::OCPDetector.new(
          config: @config.dig(:detectors, :ocp) || {}
        )
      end

      if detector_enabled?(:lsp)
        detectors << Detectors::LSPDetector.new(
          config: @config.dig(:detectors, :lsp) || {}
        )
      end

      if detector_enabled?(:isp)
        detectors << Detectors::ISPDetector.new(
          config: @config.dig(:detectors, :isp) || {}
        )
      end

      if detector_enabled?(:dip)
        detectors << Detectors::DIPDetector.new(
          config: @config.dig(:detectors, :dip) || {}
        )
      end

      # Other Design Principles
      if detector_enabled?(:law_of_demeter)
        detectors << Detectors::LawOfDemeterDetector.new(
          config: @config.dig(:detectors, :law_of_demeter) || {}
        )
      end

      if detector_enabled?(:dry)
        detectors << Detectors::DRYDetector.new(
          config: @config.dig(:detectors, :dry) || {}
        )
      end

      if detector_enabled?(:information_expert)
        detectors << Detectors::InformationExpertDetector.new(
          config: @config.dig(:detectors, :information_expert) || {}
        )
      end

      if detector_enabled?(:encapsulation)
        detectors << Detectors::EncapsulationDetector.new(
          config: @config.dig(:detectors, :encapsulation) || {}
        )
      end

      if detector_enabled?(:overuse_class_methods)
        detectors << Detectors::OveruseClassMethodsDetector.new(
          config: @config.dig(:detectors, :overuse_class_methods) || {}
        )
      end

      detectors
    end

    def build_validation_strategies(ai_service = nil)
      # Use AI-based strategies if AI service is available and enabled, otherwise use heuristic
      if ai_service&.enabled
        log "  [AIExplanationService] Using AI-based validation strategies" if @config[:verbose]
        build_ai_validation_strategies(ai_service)
      else
        log "  Using heuristic validation strategies (LLM disabled)" if @config[:verbose]
        build_heuristic_validation_strategies
      end
    end

    def build_ai_service
      return nil unless llm_enabled?

      llm_config = @config[:llm] || {}
      Services::AIExplanationService.new(config: llm_config)
    rescue LoadError => e
      log "[AIExplanationService] [WARN] AI service not available: #{e.message}" if @config[:verbose]
      nil
    end

    def llm_enabled?
      return @config[:llm_enabled] unless @config[:llm_enabled].nil?

      @config.dig(:llm, :enabled) || false
    end

    def build_ai_validation_strategies(ai_service)
      {
        # SOLID Principles - use AI-based validation strategies
        srp: Strategies::Validation::SRPValidationStrategy.new(ai_service: ai_service),
        SRP: Strategies::Validation::SRPValidationStrategy.new(ai_service: ai_service),
        ocp: Strategies::Validation::OCPValidationStrategy.new(ai_service: ai_service),
        OCP: Strategies::Validation::OCPValidationStrategy.new(ai_service: ai_service),
        lsp: Strategies::Validation::LSPValidationStrategy.new(ai_service: ai_service),
        LSP: Strategies::Validation::LSPValidationStrategy.new(ai_service: ai_service),
        isp: Strategies::Validation::ISPValidationStrategy.new(ai_service: ai_service),
        ISP: Strategies::Validation::ISPValidationStrategy.new(ai_service: ai_service),
        dip: Strategies::Validation::DIPValidationStrategy.new(ai_service: ai_service),
        DIP: Strategies::Validation::DIPValidationStrategy.new(ai_service: ai_service),
        # Other Principles
        law_of_demeter: Strategies::Validation::LawOfDemeterValidationStrategy.new(ai_service: ai_service),
        LAW_OF_DEMETER: Strategies::Validation::LawOfDemeterValidationStrategy.new(ai_service: ai_service),
        dry: Strategies::Validation::DRYValidationStrategy.new(ai_service: ai_service),
        DRY: Strategies::Validation::DRYValidationStrategy.new(ai_service: ai_service),
        information_expert: Strategies::Validation::InformationExpertValidationStrategy.new(ai_service: ai_service),
        INFORMATION_EXPERT: Strategies::Validation::InformationExpertValidationStrategy.new(ai_service: ai_service),
        encapsulation: Strategies::Validation::EncapsulationValidationStrategy.new(ai_service: ai_service),
        ENCAPSULATION: Strategies::Validation::EncapsulationValidationStrategy.new(ai_service: ai_service),
        overuse_class_methods: Strategies::Validation::OveruseClassMethodsValidationStrategy.new(ai_service: ai_service),
        OVERUSE_CLASS_METHODS: Strategies::Validation::OveruseClassMethodsValidationStrategy.new(ai_service: ai_service)
      }
    end

    def build_heuristic_validation_strategies
      default = Strategies::Validation::HeuristicValidationStrategy.new

      {
        # SOLID Principles - use heuristic strategies
        srp: Strategies::Validation::SRPValidationStrategy.new,
        SRP: Strategies::Validation::SRPValidationStrategy.new,
        ocp: default,
        OCP: default,
        lsp: default,
        LSP: default,
        isp: default,
        ISP: default,
        dip: default,
        DIP: default,
        # Other Principles
        law_of_demeter: Strategies::Validation::LawOfDemeterValidationStrategy.new,
        LAW_OF_DEMETER: Strategies::Validation::LawOfDemeterValidationStrategy.new,
        dry: default,
        DRY: default,
        information_expert: Strategies::Validation::InformationExpertValidationStrategy.new,
        INFORMATION_EXPERT: Strategies::Validation::InformationExpertValidationStrategy.new,
        encapsulation: default,
        ENCAPSULATION: default,
        overuse_class_methods: Strategies::Validation::OveruseClassMethodsValidationStrategy.new,
        OVERUSE_CLASS_METHODS: Strategies::Validation::OveruseClassMethodsValidationStrategy.new
      }
    end

    def detector_enabled?(name)
      config = @config.dig(:detectors, name)
      return true if config.nil?  # Enabled by default
      config[:enabled] != false
    end

    def log(message)
      puts message if @config[:verbose]
    end
  end
end
