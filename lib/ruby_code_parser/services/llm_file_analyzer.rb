# frozen_string_literal: true

require 'openai'

class RubyCodeParser
  module Services
    # LLMFileAnalyzer provides AI-powered file and PR-level analysis
    # using LLM (OpenAI) for comprehensive design review.
    class LLMFileAnalyzer
      attr_reader :enabled

      def initialize(client: nil, config: {})
        @config = config
        @client = client || build_client(config)
        @model = config[:model] || 'gpt-4o-mini'
        @temperature = config[:temperature] || 0.3
        @max_tokens = config[:max_tokens] || 3000
        @timeout = config[:timeout] || 60
        @enabled = api_key_present?
      end

      # Predicate method for checking if LLM is enabled
      # @return [Boolean] true if LLM is enabled and API key is present
      def enabled?
        @enabled
      end

      # Detect violations directly from LLM analysis (LLM-first mode)
      # @param file_path [String] Path to the file being analyzed
      # @param file_content [String] The source code content
      # @param diff_context [Hash] Optional diff context for focused analysis
      # @return [Array<Hash>] List of detected violations
      def detect_violations(file_path, file_content, diff_context: nil)
        log "[LLMFileAnalyzer] 🔥 LLM detecting violations for: #{file_path}" if @config[:verbose]

        if @client.nil?
          log "[LLMFileAnalyzer] ❌ ERROR: OpenAI client is nil - API call skipped!" if @config[:verbose]
          return []
        end

        prompt = build_detection_prompt(file_path, file_content, diff_context)
        log "[LLMFileAnalyzer] 📤 Sending violation detection request to LLM..." if @config[:verbose]

        begin
          response = send_to_llm_with_json_format(prompt)
          log "[LLMFileAnalyzer] 📥 Received response from LLM" if @config[:verbose]
          violations = parse_llm_violations(response)
          log "[LLMFileAnalyzer] ✅ Detected #{violations.count} violation(s)" if @config[:verbose]
          violations
        rescue => e
          log "[LLMFileAnalyzer] ❌ Detection error: #{e.message}" if @config[:verbose]
          log "[LLMFileAnalyzer] ❌ Backtrace: #{e.backtrace.first(3).join("\n")}" if @config[:verbose]
          []
        end
      end

      # Analyze a single file with LLM
      # @param path [String] File path
      # @param project_file [ProjectFile] The project file with AST and semantic data
      # @param violations [Array] Violations found in the file
      # @return [Hash] LLM analysis result
      def analyze_file(path, project_file, violations)
        log "[LLMFileAnalyzer] 🔥 Starting LLM file review for: #{path}" if @config[:verbose]
        return nil unless @enabled

        if @client.nil?
          log "[LLMFileAnalyzer] ❌ ERROR: OpenAI client is nil - API call skipped!" if @config[:verbose]
          return nil
        end

        prompt = build_file_analysis_prompt(path, project_file, violations)
        log "[LLMFileAnalyzer] 📤 Sending request to LLM (model: #{@model})..." if @config[:verbose]

        begin
          response = send_to_llm(prompt)
          log "[LLMFileAnalyzer] 📥 Received response from LLM" if @config[:verbose]
          result = parse_file_analysis(response)
          log "[LLMFileAnalyzer] ✅ File review completed" if @config[:verbose]
          result
        rescue => e
          log "[LLMFileAnalyzer] ❌ File analysis error: #{e.message}" if @config[:verbose]
          log "[LLMFileAnalyzer] ❌ Backtrace: #{e.backtrace.first(3).join("\n")}" if @config[:verbose]
          nil
        end
      end

      # Analyze entire PR with LLM
      # @param pr_info [Hash] PR information (title, repo, number, author)
      # @param file_results [Array] File analysis results
      # @return [Hash] LLM PR-level analysis
      def analyze_pr(pr_info, file_results)
        log "[LLMFileAnalyzer] 🔥 Starting LLM PR analysis for: #{pr_info[:repo]}##{pr_info[:number]}" if @config[:verbose]
        return nil unless @enabled

        if @client.nil?
          log "[LLMFileAnalyzer] ❌ ERROR: OpenAI client is nil - PR analysis skipped!" if @config[:verbose]
          return nil
        end

        prompt = build_pr_analysis_prompt(pr_info, file_results)
        log "[LLMFileAnalyzer] 📤 Sending PR request to LLM..." if @config[:verbose]

        begin
          response = send_to_llm(prompt)
          log "[LLMFileAnalyzer] 📥 Received PR response from LLM" if @config[:verbose]
          result = parse_pr_analysis(response)
          log "[LLMFileAnalyzer] ✅ PR analysis completed" if @config[:verbose]
          result
        rescue => e
          log "[LLMFileAnalyzer] ❌ PR analysis error: #{e.message}" if @config[:verbose]
          log "[LLMFileAnalyzer] ❌ Backtrace: #{e.backtrace.first(3).join("\n")}" if @config[:verbose]
          nil
        end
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
          request_timeout: @timeout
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

      def send_to_llm_with_json_format(prompt)
        @client.chat(
          parameters: {
            model: @model,
            messages: [{ role: 'user', content: prompt }],
            temperature: 0.1,  # Low temperature for deterministic results
            max_tokens: @max_tokens,
            response_format: { type: 'json_object' }
          }
        )
      end

      def build_detection_prompt(file_path, file_content, diff_context)
        # Extract file-specific metrics for context-aware prompting
        file_lines = file_content.lines.count
        class_count = file_content.scan(/^class /).count
        method_count = file_content.scan(/^\s*def /).count
        avg_method_lines = method_count > 0 ? (file_lines.to_f / method_count).round(1) : 0

        # Extract actual class and method names for context
        class_names = file_content.scan(/^class\s+(\w+)/).flatten.uniq
        method_names = file_content.scan(/^\s*def\s+(\w+)/).flatten.uniq.first(5)

        # Optimize: Use diff-only content if available to reduce tokens
        content_to_analyze = if diff_context && diff_context[:changed_lines]
                               extract_changed_sections(file_content, diff_context[:changed_lines])
                             else
                               truncate_source(file_content, max_chars: 6000)
                             end

        # File-size based expectations
        size_expectation = if file_lines < 100
                             "SMALL FILE (#{file_lines} lines). Expect FEW violations (0-2). Only report definite issues."
                           elsif file_lines <= 500
                             "MEDIUM FILE (#{file_lines} lines). Expect MODERATE violations (2-5) if issues exist."
                           else
                             "LARGE FILE (#{file_lines} lines). May have MANY violations, but only report CONFIDENT ones."
                           end

        <<~PROMPT
          You are a senior Ruby software architect conducting a code review for design principle violations.

          ## File Context
          File: #{file_path}
          Size: #{file_lines} lines (#{class_count} classes, #{method_count} methods)
          Average method length: #{avg_method_lines} lines
          Classes: #{class_names.any? ? class_names.join(', ') : 'None detected'}
          Sample methods: #{method_names.any? ? method_names.join(', ') : 'None detected'}

          ## Analysis Guidance
          #{size_expectation}

          CRITICAL: Only report violations you are CONFIDENT exist. If the code is well-designed,
          return an empty violations array. Do NOT fabricate violations to meet a quota.

          Look for:
          1. Single Responsibility Principle violations
          2. Methods exceeding 40 lines
          3. Classes with excessive responsibilities
          4. Tight coupling and Law of Demeter violations
          5. Poor abstraction opportunities
          6. Code duplication (DRY violations)

          Return ONLY valid JSON:

          {
            "violations": [
              {
                "type": "Single Responsibility Principle",
                "location": "ClassName#method_name or line X",
                "severity": "low|medium|high",
                "reason": "Specific explanation referencing actual code",
                "confidence": 0.0-1.0
              }
            ]
          }

          Code to analyze:
          ```ruby
          #{content_to_analyze}
          ```
        PROMPT
      end

      def parse_llm_violations(response)
        content = response.dig('choices', 0, 'message', 'content')
        return [] unless content

        # Debug logging for raw LLM response
        if @config[:debug_llm]
          log "[LLM DEBUG] ==== Raw LLM Response ===="
          log "[LLM DEBUG] Length: #{content.length} characters"
          log "[LLM DEBUG] Preview: #{content[0..500]}"

          # Save full response to file for analysis
          require 'fileutils'
          debug_dir = File.join(Dir.pwd, 'llm_debug')
          FileUtils.mkdir_p(debug_dir)
          timestamp = Time.now.strftime('%Y%m%d_%H%M%S_%L')
          File.open(File.join(debug_dir, "llm_response_#{timestamp}.json"), 'w') do |f|
            f.write(content)
          end
          log "[LLM DEBUG] Saved to: llm_debug/llm_response_#{timestamp}.json"
          log "[LLM DEBUG] ==========================="
        end

        # Extract JSON from response (LLMs sometimes add text before/after)
        json_start = content.index('{')
        json_end = content.rindex('}') + 1
        json_content = content[json_start..json_end] if json_start && json_end

        return [] unless json_content

        parsed = JSON.parse(json_content)
        violations = parsed['violations'] || []

        # Validate each violation has required fields
        violations = violations.select do |v|
          has_type = !v['type'].nil? && !v['type'].empty?
          has_location = !v['location'].nil? && !v['location'].empty?
          has_reason = !v['reason'].nil? && !v['reason'].empty?
          has_severity = !v['severity'].nil? && !v['severity'].empty?

          has_all = has_type && has_location && has_reason && has_severity

          unless has_all
            log "[LLM DEBUG] Skipping invalid violation: type=#{has_type}, location=#{has_location}, reason=#{has_reason}, severity=#{has_severity}" if @config[:debug_llm]
          end

          has_all
        end

        # Log validation results
        if @config[:debug_llm]
          original_count = parsed['violations']&.count || 0
          filtered_count = violations.count
          log "[LLM DEBUG] Validated #{filtered_count}/#{original_count} violations"
        end

        # Normalize violation structure to match heuristic format
        violations.map do |v|
          {
            type: v['type'],
            location: { file: 'unknown', line: extract_line_number(v['location']) },
            reason: v['reason'],
            confidence: v['confidence'] || 0.7,
            severity: normalize_severity(v['severity']),
            source: 'llm'
          }
        end
      rescue JSON::ParserError => e
        log "[LLMFileAnalyzer] Failed to parse LLM JSON: #{e.message}" if @config[:verbose]
        log "[LLMFileAnalyzer] Problematic content: #{content[0..200]}..." if @config[:verbose]
        []
      end

      def extract_line_number(location_string)
        # Extract line number from strings like "line 42" or "UserController#login (line 15)"
        match = location_string.to_s.match(/line (\d+)/)
        match ? match[1].to_i : 1
      end

      def normalize_severity(severity)
        case severity.to_s.downcase
        when 'high' then :high
        when 'medium' then :medium
        when 'low' then :low
        else :medium
        end
      end

      def extract_changed_sections(source, changed_lines)
        return source unless changed_lines && changed_lines.any?

        lines = source.lines
        max_line = changed_lines.max
        min_line = changed_lines.min

        # Include context around changed lines (10 lines before/after)
        context_lines = 10
        start_line = [0, min_line - context_lines - 1].max
        end_line = [lines.length, max_line + context_lines].min

        # Add line numbers for clarity
        relevant_lines = lines[start_line...end_line].map.with_index(start_line + 1) do |line, num|
          "#{num.to_s.rjust(4)}: #{line}"
        end

        "// Showing lines #{start_line + 1}-#{end_line} (focused on changed code)\n" + relevant_lines.join
      end

      def build_file_analysis_prompt(path, project_file, violations)
        source = project_file.source
        # Truncate source if too long
        source = truncate_source(source, max_chars: 4000)

        violations_summary = violations.map do |v|
          v_hash = v.to_h
          "- #{v_hash[:type]}: #{v_hash[:reason]} (line #{v_hash.dig(:location, :line)})"
        end.join("\n")

        <<~PROMPT
          You are an expert Ruby code reviewer analyzing a file for design principles and code quality.

          File: #{path}

          Violations Found (#{violations.count}):
          #{violations_summary.empty? ? "No violations detected." : violations_summary}

          Code:
          ```ruby
          #{source}
          ```

          Provide a JSON response with:
          {
            "overall_assessment": "Brief 2-3 sentence overall assessment of the file",
            "strengths": ["First strength", "Second strength"],
            "concerns": ["First concern", "Second concern"],
            "recommendations": ["First actionable recommendation", "Second recommendation"],
            "priority": "high|medium|low",
            "design_pattern_suggestions": ["Pattern that could improve this code"]
          }
        PROMPT
      end

      def build_pr_analysis_prompt(pr_info, file_results)
        files_summary = file_results.map do |fr|
          violations_count = fr.violations.count
          status = fr.status
          "- #{fr.filename} (#{status}): #{violations_count} violation(s)"
        end.join("\n")

        total_violations = file_results.sum { |fr| fr.violations.count }
        files_with_issues = file_results.count { |fr| fr.violations.any? }

        <<~PROMPT
          You are an expert code reviewer analyzing a pull request for design quality and best practices.

          PR: #{pr_info[:repo]}##{pr_info[:number]}
          Title: #{pr_info[:title]}
          Author: #{pr_info[:author]}

          Files Changed (#{file_results.count}):
          #{files_summary}

          Summary:
          - Total files analyzed: #{file_results.count}
          - Files with violations: #{files_with_issues}
          - Total violations: #{total_violations}

          Provide a JSON response with:
          {
            "overall_assessment": "Brief 2-3 sentence assessment of this PR",
            "key_findings": ["First key finding", "Second key finding"],
            "design_concerns": ["Any design-level concerns"],
            "suggested_review_comments": ["Specific comments to leave on the PR"],
            "approval_recommendation": "approve|request_changes|comment",
            "priority_violations": ["Types of violations that need immediate attention"]
          }
        PROMPT
      end

      def parse_file_analysis(response)
        content = response.dig('choices', 0, 'message', 'content')
        return nil unless content

        parsed = JSON.parse(content)
        {
          overall_assessment: parsed['overall_assessment'] || '',
          strengths: Array(parsed['strengths'] || []),
          concerns: Array(parsed['concerns'] || []),
          recommendations: Array(parsed['recommendations'] || []),
          priority: parsed['priority'] || 'medium',
          design_pattern_suggestions: Array(parsed['design_pattern_suggestions'] || []),
          model: @model,
          analyzed_at: Time.now.iso8601
        }
      rescue JSON::ParserError => e
        log "[LLMFileAnalyzer] Failed to parse file analysis: #{e.message}" if @config[:verbose]
        nil
      end

      def parse_pr_analysis(response)
        content = response.dig('choices', 0, 'message', 'content')
        return nil unless content

        parsed = JSON.parse(content)
        {
          overall_assessment: parsed['overall_assessment'] || '',
          key_findings: Array(parsed['key_findings'] || []),
          design_concerns: Array(parsed['design_concerns'] || []),
          suggested_review_comments: Array(parsed['suggested_review_comments'] || []),
          approval_recommendation: parsed['approval_recommendation'] || 'comment',
          priority_violations: Array(parsed['priority_violations'] || []),
          model: @model,
          analyzed_at: Time.now.iso8601
        }
      rescue JSON::ParserError => e
        log "[LLMFileAnalyzer] Failed to parse PR analysis: #{e.message}" if @config[:verbose]
        nil
      end

      def truncate_source(source, max_chars:)
        return source if source.length <= max_chars

        # Try to truncate at a reasonable point
        truncated = source[0...max_chars]
        last_newline = truncated.rindex("\n")
        last_newline ? truncated[0...last_newline] : truncated
      end

      def log(message)
        puts message if @config[:verbose]
      end
    end
  end
end
