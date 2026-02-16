# frozen_string_literal: true

require_relative '../prompts/prompt_templates'

class RubyCodeParser
  module Strategies
    module Validation
      # Base class for validation strategies that use AI to explain violations
      class BaseValidationStrategy
        attr_reader :ai_service

        def initialize(ai_service: nil)
          @ai_service = ai_service
        end

        # Validate a violation candidate and generate AI-powered analysis
        # @param candidate [ViolationCandidate] The violation candidate to validate
        # @param llm_client [Object] The LLM client (deprecated, use ai_service)
        # @return [ValidatedViolation] The validated violation with AI analysis
        def validate(candidate, llm_client = nil)
          # If no AI service is available, use heuristic fallback
          return heuristic_validation(candidate) unless ai_service&.enabled

          # Use provided ai_service or fall back to creating one from llm_client
          service = ai_service || create_ai_service(llm_client)

          # If still no service, use heuristic
          return heuristic_validation(candidate) unless service&.enabled

          # Build violation hash from candidate
          violation_hash = candidate_to_hash(candidate)

          # Get AI analysis
          analysis = service.analyze_violation(violation_hash)

          # Build validated violation
          build_validated_violation(candidate, analysis)
        rescue StandardError => e
          # Fallback to basic validation if AI fails
          fallback_validation(candidate, e)
        end

        # Get the principle type this strategy validates
        # @return [Symbol] The principle type (e.g., :srp, :ocp)
        def principle_type
          @principle_type ||= self.class.name
            .gsub(/.*ValidationStrategy/, '')
            .gsub(/([A-Z])/, '_\1')
            .downcase
            .sub(/^_/, '')
            .to_sym
        end

        protected

        # Create an AI explanation service from an LLM client
        def create_ai_service(llm_client)
          require_relative '../../services/ai_explanation_service'
          RubyCodeParser::Services::AIExplanationService.new(client: llm_client)
        end

        # Convert a violation candidate to a hash for AI analysis
        def candidate_to_hash(candidate)
          {
            type: candidate.type,              # ViolationCandidate uses :type
            class_name: candidate.class_name,   # Add class name for context
            line: candidate.line_number,        # Add line number
            file_path: candidate.file_path,
            reason: candidate.reason,           # ViolationCandidate uses :reason
            message: candidate.reason,          # Alias for compatibility
            context: candidate.context,         # Add code context
            code: candidate.context,            # Alias for code
            node: nil                           # ViolationCandidate doesn't have node field
          }
        end

        # Build a ValidatedViolation from the analysis results
        def build_validated_violation(candidate, analysis)
          confidence = calculate_confidence(analysis)

          ValidatedViolation.new(
            candidate: candidate,
            is_violation: analysis[:success] ? true : confidence >= 0.5,
            llm_justification: analysis[:explanation] || analysis[:justification] || '',
            suggested_refactor: analysis[:suggested_refactor] || analysis[:suggestion] || '',
            confidence: confidence,
            severity: normalize_severity(analysis[:severity]),
            impact: analysis[:impact] || [],
            refactoring_steps: analysis[:refactoring_steps] || [],
            benefits: analysis[:benefits] || [],
            ai_metadata: {
              model: analysis[:model],
              analyzed_at: analysis[:analyzed_at]
            }
          )
        end

        # Calculate confidence score from analysis
        def calculate_confidence(analysis)
          severity_to_confidence = {
            critical: 0.95,
            high: 0.85,
            medium: 0.65,
            low: 0.45,
            'critical' => 0.95,
            'high' => 0.85,
            'medium' => 0.65,
            'low' => 0.45
          }
          severity_to_confidence[analysis[:severity]] || 0.6
        end

        # Normalize severity value
        def normalize_severity(severity)
          return :medium if severity.nil?

          case severity.to_s.downcase
          when 'critical' then :critical
          when 'high' then :high
          when 'medium' then :medium
          when 'low' then :low
          else :medium
          end
        end

        # Fallback validation when AI service fails
        def fallback_validation(candidate, error)
          ValidatedViolation.new(
            candidate: candidate,
            is_violation: true,
            llm_justification: "AI analysis unavailable: #{error.message}. Original detection: #{candidate.reason}",
            suggested_refactor: '',
            confidence: 0.5,
            severity: :medium,
            impact: [],
            refactoring_steps: [],
            benefits: [],
            ai_metadata: {
              error: error.class.name,
              error_message: error.message
            }
          )
        end

        # Heuristic validation when AI service is not available
        def heuristic_validation(candidate)
          confidence = candidate.score || 0.5

          # Cap confidence based on score bands
          confidence = case confidence
                       when 0.9..1.0 then 0.95
                       when 0.7..0.9 then 0.8
                       when 0.5..0.7 then 0.75
                       else 0.6
                       end

          ValidatedViolation.new(
            candidate: candidate,
            is_violation: confidence >= 0.5,
            confidence: confidence,
            justification: "Heuristic validation based on static analysis signals.",
            suggestion: "Review the design principle and refactor accordingly.",
            llm_justification: "Heuristic validation: #{candidate.reason}",
            suggested_refactor: "Review the code against the cited design principle.",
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
