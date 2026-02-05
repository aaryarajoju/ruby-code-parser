class RubyCodeParser
  module Strategies
    module Validation
      class BasePromptStrategy
        def initialize(principle:)
          @principle = principle
        end

        def build_prompt(candidate:, semantic_model:)
          raise NotImplementedError
        end

        protected

        def class_source(candidate, semantic_model)
          semantic_model.fetch_class(candidate.constant)&.source || candidate.context.to_s
        end

        def summary(candidate)
          <<~SUMMARY
            Candidate:
              - Principle: #{@principle.upcase}
              - File: #{candidate.file}
              - Class: #{candidate.constant}
              - Score: #{candidate.score}
              - Reason: #{candidate.reason}
          SUMMARY
        end
      end

      class ChainOfThoughtPromptStrategy < BasePromptStrategy
        def build_prompt(candidate:, semantic_model:)
          <<~PROMPT
            You are validating a #{@principle.upcase} violation candidate.
            Follow chain-of-thought reasoning and respond in JSON with keys: confidence (0-1), justification, suggestion.

            #{summary(candidate)}

            Relevant source:
            #{class_source(candidate, semantic_model)}

            Steps:
              1. Explain whether the heuristics actually imply a #{@principle.upcase} violation.
              2. Mention concrete lines or behaviors you relied on.
              3. Provide one actionable refactoring tip.
          PROMPT
        end
      end

      class EnsemblePromptStrategy < BasePromptStrategy
        def build_prompt(candidate:, semantic_model:)
          <<~PROMPT
            Evaluate the following #{@principle.upcase} violation using ensemble thinking (rules + counterexamples).
            Return JSON with keys confidence, justification, suggestion.

            #{summary(candidate)}

            Evidence block:
            #{candidate.context}

            Counter arguments:
              - Could the class legitimately need these behaviors?
              - Are there domain reasons to skip enforcement?
          PROMPT
        end
      end

      class ExampleBasedPromptStrategy < BasePromptStrategy
        EXAMPLE = <<~EXAMPLE.freeze
          Example:
          class GodObject
            def load; end
            def save; end
            def email; end
            def export; end
          end
          -> Violates SRP because unrelated actions live together.
        EXAMPLE

        def build_prompt(candidate:, semantic_model:)
          <<~PROMPT
            Compare the candidate below with the reference example and decide whether it breaks #{@principle.upcase}.
            Respond in JSON (confidence, justification, suggestion).

            Reference:
            #{EXAMPLE}

            Candidate summary:
            #{summary(candidate)}

            Source excerpt:
            #{class_source(candidate, semantic_model)[0..1000]}
          PROMPT
        end
      end
    end
  end
end
