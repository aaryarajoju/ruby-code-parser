# frozen_string_literal: true

require 'openai'
require_relative '../strategies/prompts/prompt_templates'

class RubyCodeParser
  module Services
    # AIExplanationService provides AI-powered explanations for design violations
    # using LLM (OpenAI) with structured prompts for each design principle.
    class AIExplanationService
      attr_reader :client, :model, :temperature, :enabled

      def initialize(client: nil, config: {})
        @config = config
        @client = client || build_client(config)
        @model = config[:model] || 'gpt-4o-mini'
        @temperature = config[:temperature] || 0.2
        @max_tokens = config[:max_tokens] || 2000
        @timeout = config[:timeout] || 30
        @enabled = api_key_present?
      end

      # Analyze a violation and return AI-powered explanation
      # @param violation_hash [Hash] Violation details including type, class_name, reason, context, code
      # @return [Hash] Analysis with success, severity, explanation, suggested_refactor, impact, refactoring_steps, benefits
      def analyze_violation(violation_hash)
        return fallback_result(violation_hash) unless @enabled

        principle = violation_hash[:type] || violation_hash[:smell_type]
        prompt = Strategies::Prompts::PromptTemplates.for(principle, violation_hash)

        begin
          response = send_to_llm(prompt)
          parse_response(response)
        rescue => e
          warn "[AIExplanationService] Error: #{e.message}"
          warn e.backtrace.first(3).join("\n") if @config[:verbose]
          fallback_result(violation_hash, error: e)
        end
      end

      # Generate a code explanation for educational purposes
      # @param code [String] The code to explain
      # @param context [Hash] Additional context
      # @return [Hash] Explanation with summary, key_points, suggestions
      def explain_code(code, context: {})
        return { summary: 'AI not available', key_points: [], suggestions: [] } unless @enabled

        prompt = build_code_explanation_prompt(code, context)

        begin
          response = send_to_llm(prompt)
          parse_code_explanation(response)
        rescue => e
          warn "[AIExplanationService] Code explanation error: #{e.message}"
          { summary: 'Explanation unavailable', key_points: [], suggestions: [] }
        end
      end

      # Suggest refactoring for a specific violation
      # @param violation_hash [Hash] Violation details
      # @return [String] Detailed refactoring suggestion
      def suggest_refactoring(violation_hash)
        return "Review the design principle and refactor accordingly." unless @enabled

        result = analyze_violation(violation_hash)
        return result[:suggested_refactor] if result[:success]

        "Consider refactoring to follow #{violation_hash[:type]} principle."
      end

      # Get principle information
      # @param principle [Symbol] The design principle
      # @return [Hash] Principle description
      def principle_info(principle)
        Strategies::Prompts::PromptTemplates.principle_description(principle)
      end

      private

      def api_key_present?
        !!(@config[:api_key] || ENV['OPENAI_API_KEY'])
      end

      def build_client(config)
        api_key = config[:api_key] || ENV['OPENAI_API_KEY']
        return nil unless api_key

        ::OpenAI::Client.new(
          access_token: api_key,
          uri_base: config[:base_url] || 'https://api.openai.com/',
          request_timeout: config[:timeout] || 30
        )
      end

      def send_to_llm(prompt)
        @client.chat(
          parameters: {
            model: @model,
            messages: [{ role: 'user', content: prompt }],
            temperature: @temperature,
            max_tokens: @max_tokens,
            response_format: { type: 'json_object' }
          }
        )
      end

      def parse_response(response)
        content = response.dig('choices', 0, 'message', 'content')
        return error_result("No content in response") unless content

        parsed = JSON.parse(content)
        normalize_response(parsed)
      rescue JSON::ParserError => e
        warn "[AIExplanationService] Failed to parse JSON: #{e.message}"
        error_result("Failed to parse AI response")
      end

      def normalize_response(parsed)
        {
          success: parsed['success'] != false, # Default to true if not explicitly false
          severity: normalize_severity(parsed['severity']),
          explanation: parsed['explanation'] || parsed['justification'] || '',
          suggested_refactor: parsed['suggested_refactor'] || parsed['suggestion'] || '',
          impact: Array(parsed['impact'] || []),
          refactoring_steps: Array(parsed['refactoring_steps'] || []),
          benefits: Array(parsed['benefits'] || []),
          model: parsed['model'] || @model,
          analyzed_at: parsed['analyzed_at'] || Time.now.iso8601
        }
      end

      def parse_code_explanation(response)
        content = response.dig('choices', 0, 'message', 'content')
        return { summary: 'No content', key_points: [], suggestions: [] } unless content

        parsed = JSON.parse(content)
        {
          summary: parsed['summary'] || '',
          key_points: Array(parsed['key_points'] || []),
          suggestions: Array(parsed['suggestions'] || [])
        }
      rescue JSON::ParserError
        { summary: 'Parse error', key_points: [], suggestions: [] }
      end

      def normalize_severity(severity)
        case severity.to_s.downcase
        when 'critical' then :critical
        when 'high' then :high
        when 'medium' then :medium
        when 'low' then :low
        else :medium
        end
      end

      def build_code_explanation_prompt(code, context)
        <<~PROMPT
          You are an expert Ruby code analyst. Explain this code in a clear, educational way.

          ```ruby
          #{code}
          ```

          Context: #{context[:description] || 'General code review'}

          Provide a JSON response with:
          {
            "summary": "Brief 1-2 sentence explanation",
            "key_points": ["First key point about the code", "Second key point"],
            "suggestions": ["First suggestion for improvement if applicable"]
          }
        PROMPT
      end

      def fallback_result(violation_hash, error: nil)
        principle = violation_hash[:type] || violation_hash[:smell_type] || 'design'
        {
          success: false,
          severity: :medium,
          explanation: error ? "AI analysis unavailable: #{error.message}" : "AI analysis not enabled. Original detection: #{violation_hash[:reason] || violation_hash[:message]}",
          suggested_refactor: '',
          impact: [],
          refactoring_steps: [],
          benefits: [],
          model: 'fallback',
          analyzed_at: Time.now.iso8601
        }
      end

      def error_result(message)
        {
          success: false,
          severity: :medium,
          explanation: message,
          suggested_refactor: '',
          impact: [],
          refactoring_steps: [],
          benefits: [],
          model: 'error',
          analyzed_at: Time.now.iso8601
        }
      end
    end
  end
end
