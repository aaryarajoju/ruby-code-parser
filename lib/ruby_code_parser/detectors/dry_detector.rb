class RubyCodeParser
  module Detectors
    # DRYDetector detects Don't Repeat Yourself violations
    #
    # DRY violations occur when:
    # - Similar code blocks appear multiple times
    # - Methods have very similar structure (structural duplicates)
    # - Copy-paste patterns are evident
    class DRYDetector < BaseDetector
      def default_config
        {
          enabled: true,
          min_similarity: 0.8,    # Minimum similarity to consider duplicate
          min_method_size: 3,     # Minimum lines to check for duplication
          max_reports: 5          # Maximum duplicate reports per class
        }
      end

      def detector_type
        :DRY
      end

      def analyze(class_info, file_path: nil)
        violations = []

        all_methods = (class_info.methods || []) + (class_info.class_methods || [])
        
        # Need at least 2 methods to find duplicates
        return violations if all_methods.count < 2

        # Find similar method pairs
        duplicates = find_duplicates(all_methods)

        duplicates.first(@config[:max_reports]).each do |dup|
          violations << build_candidate(
            class_info,
            method_info: dup[:method1],
            file_path: file_path,
            score: dup[:similarity],
            reason: "Methods `#{dup[:method1].name}` and `#{dup[:method2].name}` have #{(dup[:similarity] * 100).round}% structural similarity. Consider extracting common logic.",
            context: "# Method 1: #{dup[:method1].name}\n# Method 2: #{dup[:method2].name}\n# Similarity: #{(dup[:similarity] * 100).round}%"
          )
        end

        violations
      end

      private

      def find_duplicates(methods)
        duplicates = []
        checked = Set.new

        methods.each_with_index do |method1, i|
          next if too_small?(method1)

          methods[(i + 1)..-1].each do |method2|
            next if too_small?(method2)

            pair_key = [method1.name, method2.name].sort.join('|')
            next if checked.include?(pair_key)
            checked << pair_key

            similarity = calculate_similarity(method1, method2)

            if similarity >= @config[:min_similarity]
              duplicates << {
                method1: method1,
                method2: method2,
                similarity: similarity
              }
            end
          end
        end

        duplicates.sort_by { |d| -d[:similarity] }
      end

      def too_small?(method)
        return true unless method.body_source
        method.body_source.lines.count < @config[:min_method_size]
      end

      def calculate_similarity(method1, method2)
        # Use structural hash for quick comparison
        return 1.0 if method1.structural_hash == method2.structural_hash

        # Normalize and compare source
        source1 = normalize_source(method1.body_source)
        source2 = normalize_source(method2.body_source)

        return 0.0 if source1.empty? || source2.empty?

        # Token-based similarity
        tokens1 = tokenize(source1)
        tokens2 = tokenize(source2)

        return 0.0 if tokens1.empty? || tokens2.empty?

        common = (tokens1 & tokens2).count
        total = [tokens1.count, tokens2.count].max

        common.to_f / total
      end

      def normalize_source(source)
        return '' if source.nil?

        source
          .gsub(/#.*$/, '')           # Remove comments
          .gsub(/"[^"]*"/, '""')      # Normalize strings
          .gsub(/'[^']*'/, "''")      # Normalize strings
          .gsub(/:\w+/, ':sym')       # Normalize symbols
          .gsub(/\d+/, '0')           # Normalize numbers
          .gsub(/\s+/, ' ')           # Collapse whitespace
          .strip
      end

      def tokenize(source)
        source.scan(/\b\w+\b/)
      end
    end
  end
end
