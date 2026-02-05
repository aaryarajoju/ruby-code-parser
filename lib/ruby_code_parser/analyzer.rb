require 'json'
require_relative 'data_models'
require_relative 'strategies/validation/prompt_strategies'

class RubyCodeParser
  class NullLLMClient
    def chat(parameters:)
      confidence = [[parameters[:messages].last[:content].length / 400.0, 0.55].max, 0.95].min
      payload = {
        confidence: confidence,
        justification: 'Heuristic fallback confirmation based on strong static signals.',
        suggestion: 'Extract collaborators and follow the cited principle.'
      }

      {
        'choices' => [
          { 'message' => { 'content' => JSON.dump(payload) } }
        ]
      }
    end
  end

  class ViolationAnalyzer
    def initialize(llm_client:, strategy_map:, approval_threshold: 0.6)
      @llm_client = llm_client
      @strategy_map = strategy_map
      @approval_threshold = approval_threshold
    end

    def analyze(candidates, semantic_model)
      candidates.map do |candidate|
        strategy = @strategy_map[candidate.type] || @strategy_map[:default]
        prompt = strategy.build_prompt(candidate: candidate, semantic_model: semantic_model)
        response = fetch_response(prompt)
        validated = cap_confidence(candidate, parse_response(response, candidate))
        next if validated.confidence < @approval_threshold

        validated
      end.compact
    end

    private

    def fetch_response(prompt)
      return fallback(prompt) unless @llm_client.respond_to?(:chat)

      @llm_client.chat(
        parameters: {
          model: ENV.fetch('OPENAI_MODEL', 'gpt-4o-mini'),
          temperature: 0.2,
          messages: [
            { role: 'system', content: 'You are a senior software design reviewer confirming SOLID violations.' },
            { role: 'user', content: prompt }
          ]
        }
      )
    rescue StandardError => e
      warn "[ViolationAnalyzer] Falling back to heuristic validation (#{e.message})"
      fallback(prompt)
    end

    def fallback(prompt)
      confidence = [[prompt.length / 500.0, 0.55].max, 0.9].min
      payload = {
        confidence: confidence,
        justification: 'Static heuristics produced a strong signal; LLM unavailable.',
        suggestion: 'Refactor per reported guideline.'
      }

      {
        'choices' => [
          { 'message' => { 'content' => JSON.dump(payload) } }
        ]
      }
    end

    def parse_response(response, candidate)
      content = response.dig('choices', 0, 'message', 'content').to_s.strip
      data = JSON.parse(content, symbolize_names: true)
      ValidatedViolation.new(
        candidate: candidate,
        confidence: data[:confidence].to_f,
        justification: data[:justification] || 'LLM provided no justification.',
        suggested_fix: data[:suggestion] || 'No suggestion provided.'
      )
    rescue JSON::ParserError
      default_confidence = [candidate.score + 0.2, 0.95].min
      ValidatedViolation.new(
        candidate: candidate,
        confidence: default_confidence,
        justification: content.empty? ? 'Empty LLM response.' : content,
        suggested_fix: 'Refactor per heuristic advice.'
      )
    end

    def cap_confidence(candidate, validated)
      cap = [validated.confidence, candidate.score.to_f + 0.2].min
      return validated if cap == validated.confidence

      ValidatedViolation.new(
        candidate: validated.candidate,
        confidence: cap,
        justification: validated.justification,
        suggested_fix: validated.suggested_fix
      )
    end
  end
end
