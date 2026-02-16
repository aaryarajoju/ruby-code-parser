class RubyCodeParser
  module Support
    # TextMetrics provides helper functions for analyzing code text
    module TextMetrics
      module_function

      # Calculate similarity between two strings (0.0 to 1.0)
      def similarity(str1, str2)
        return 1.0 if str1 == str2
        return 0.0 if str1.nil? || str2.nil? || str1.empty? || str2.empty?

        # Normalize whitespace
        s1 = normalize(str1)
        s2 = normalize(str2)

        return 1.0 if s1 == s2

        # Simple token-based similarity
        tokens1 = s1.split(/\W+/)
        tokens2 = s2.split(/\W+/)

        return 0.0 if tokens1.empty? || tokens2.empty?

        common = (tokens1 & tokens2).count
        total = [tokens1.count, tokens2.count].max

        common.to_f / total
      end

      # Normalize code for comparison
      def normalize(code)
        return '' if code.nil?

        code
          .gsub(/\s+/, ' ')      # Collapse whitespace
          .gsub(/#.*$/, '')      # Remove comments
          .strip
      end

      # Count lines of code (excluding blank lines and comments)
      def loc(code)
        return 0 if code.nil? || code.empty?

        code.lines.count do |line|
          stripped = line.strip
          !stripped.empty? && !stripped.start_with?('#')
        end
      end

      # Calculate cyclomatic complexity approximation
      def cyclomatic_complexity(code)
        return 1 if code.nil? || code.empty?

        # Count decision points
        decision_keywords = %w[if unless elsif else when while until for rescue]
        
        count = 1  # Base complexity
        decision_keywords.each do |keyword|
          count += code.scan(/\b#{keyword}\b/).count
        end

        # Count boolean operators
        count += code.scan(/\b(and|or|&&|\|\|)\b/).count

        count
      end

      # Extract method signature for hashing
      def method_signature(name, parameters)
        "#{name}(#{parameters&.join(', ')})"
      end

      # Generate structural hash for duplicate detection
      def structural_hash(code)
        return 0 if code.nil? || code.empty?

        # Normalize and remove literals
        normalized = code
          .gsub(/"[^"]*"/, '""')      # Remove string literals
          .gsub(/'[^']*'/, "''")      # Remove single-quoted strings
          .gsub(/:\w+/, ':sym')       # Normalize symbols
          .gsub(/\d+/, '0')           # Normalize numbers
          .gsub(/\s+/, ' ')           # Collapse whitespace
          .strip

        normalized.hash
      end

      # Calculate readability score (0.0 to 1.0, higher is more readable)
      def readability_score(code)
        return 1.0 if code.nil? || code.empty?

        penalties = 0.0

        # Penalize very long lines
        code.lines.each do |line|
          penalties += 0.05 if line.length > 100
          penalties += 0.1 if line.length > 120
        end

        # Penalize deep nesting
        max_indent = code.lines.map { |l| l[/^\s*/].length }.max || 0
        penalties += (max_indent / 4) * 0.05 if max_indent > 12

        # Penalize very long methods
        loc_count = loc(code)
        penalties += 0.1 if loc_count > 20
        penalties += 0.2 if loc_count > 40

        [1.0 - penalties, 0.0].max
      end
    end
  end
end
