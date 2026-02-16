# frozen_string_literal: true

class RubyCodeParser
  module Strategies
    module Validation
      # HeuristicValidationStrategy validates using static analysis scores only
      # No LLM required - uses the detector's confidence score
      class HeuristicValidationStrategy < BaseValidationStrategy
        def initialize(min_confidence: 0.5, **kwargs)
          # min_confidence is ignored here, used at analyzer level
          # Pass any other kwargs to parent (like ai_service)
          super(**kwargs)
        end

        def validate(candidate, llm_client = nil)
          # Use the heuristic score directly
          confidence = candidate.score || 0.5

          # Cap confidence based on score bands
          confidence = case confidence
                       when 0.9..1.0 then 0.95
                       when 0.7..0.9 then 0.8
                       when 0.5..0.7 then 0.75
                       else 0.6
                       end

          # Build validated violation with basic fields
          ValidatedViolation.new(
            candidate: candidate,
            is_violation: confidence >= 0.5,
            confidence: confidence,
            justification: "Heuristic fallback confirmation based on strong static signals.",
            suggestion: "Extract collaborators and follow the cited principle.",
            llm_justification: "Heuristic validation: #{candidate.reason}",
            suggested_refactor: "Review the design principle and refactor accordingly.",
            severity: :medium,
            impact: [],
            refactoring_steps: [],
            benefits: [],
            ai_metadata: { model: 'heuristic' }
          )
        end
      end
    end
  end
end
