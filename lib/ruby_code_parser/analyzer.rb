class RubyCodeParser
  # Analyzer validates violation candidates using LLM or heuristic strategies
  #
  # When LLM is not available, it falls back to heuristic validation
  # which uses the detector's confidence scores.
  class Analyzer
    def initialize(validation_strategies: {}, llm_client: nil, config: {})
      @strategies = validation_strategies
      @llm_client = llm_client
      @config = default_config.merge(config)
      @default_strategy = Strategies::Validation::HeuristicValidationStrategy.new(
        min_confidence: @config[:min_confidence]
      )
    end

    # Analyze and validate violation candidates
    # @param candidates [Array<ViolationCandidate>] Candidates from detectors
    # @return [Array<ValidatedViolation>] Validated violations
    def analyze(candidates)
      return [] if candidates.nil? || candidates.empty?

      candidates.map do |candidate|
        validate_candidate(candidate)
      end.select do |violation|
        violation.is_violation && violation.confidence >= @config[:min_confidence]
      end
    end

    private

    def default_config
      {
        min_confidence: 0.6,
        use_llm: false  # Default to heuristic-only
      }
    end

    def validate_candidate(candidate)
      strategy = find_strategy(candidate.type)

      begin
        if @config[:use_llm] && @llm_client
          strategy.validate(candidate, @llm_client)
        else
          strategy.validate(candidate, nil)
        end
      rescue => e
        # Fallback to heuristic on any error
        @default_strategy.validate(candidate, nil)
      end
    end

    def find_strategy(type)
      type_sym = type.to_s.downcase.to_sym
      @strategies[type_sym] || @strategies[type] || @default_strategy
    end
  end
end
