class RubyCodeParser
  # Reporter generates console output for analysis results
  #
  # For file-based analysis, this provides quick feedback.
  # For PR analysis, use PRReportService for full reports.
  class Reporter
    def initialize(config: {})
      @config = default_config.merge(config)
    end

    # Generate console report
    # @param violations [Array<ValidatedViolation>] Validated violations
    # @return [Array<ValidatedViolation>] Same violations (for chaining)
    def generate(violations)
      return violations if violations.nil?

      violations = [violations] unless violations.is_a?(Array)

      if violations.empty?
        puts "\n✓ No design principle violations detected." if @config[:verbose]
        return violations
      end

      puts "\n" + "=" * 60
      puts "DESIGN PRINCIPLES ANALYSIS REPORT"
      puts "=" * 60
      puts "Found #{violations.length} violation(s)\n\n"

      # Group by type
      by_type = violations.group_by { |v| v.type }

      by_type.each do |type, type_violations|
        puts "#{format_type(type)} (#{type_violations.count})"
        puts "-" * 40

        type_violations.each_with_index do |violation, idx|
          print_violation(violation, idx + 1)
        end

        puts ""
      end

      puts "=" * 60
      violations
    end

    private

    def default_config
      { verbose: true }
    end

    def format_type(type)
      case type.to_s.upcase
      when 'SRP' then '📦 Single Responsibility Principle'
      when 'LAW_OF_DEMETER' then '🔗 Law of Demeter'
      when 'INFORMATION_EXPERT' then '📋 Information Expert'
      when 'OVERUSE_CLASS_METHODS' then '⚙️ Overuse of Class Methods'
      else type.to_s
      end
    end

    def print_violation(violation, index)
      v = violation.respond_to?(:to_h) ? violation.to_h : violation
      candidate = violation.respond_to?(:candidate) ? violation.candidate : violation

      puts "  #{index}. #{v[:class] || candidate&.class_name || 'Unknown'}"
      puts "     File: #{v[:file] || candidate&.file_path || 'Unknown'}"
      puts "     Line: #{v.dig(:location, :line) || candidate&.line_number || '?'}"
      puts "     Confidence: #{format_confidence(v[:confidence] || violation.confidence)}"
      puts "     Reason: #{v[:reason] || candidate&.reason || 'N/A'}"
      
      if v[:justification] || violation.respond_to?(:justification)
        puts "     Analysis: #{v[:justification] || violation.justification}"
      end

      if v[:suggestion] || violation.respond_to?(:suggestion)
        puts "     💡 Suggestion: #{v[:suggestion] || violation.suggestion}"
      end

      puts ""
    end

    def format_confidence(confidence)
      return "N/A" if confidence.nil?
      percentage = (confidence * 100).round
      emoji = case percentage
              when 80..100 then "🔴"
              when 60..79 then "🟡"
              else "🟢"
              end
      "#{emoji} #{percentage}%"
    end
  end
end
