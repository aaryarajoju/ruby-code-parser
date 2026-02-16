class RubyCodeParser
  module Detectors
    # DIPDetector detects Dependency Inversion Principle violations
    #
    # The Dependency Inversion Principle states that:
    # - High-level modules should not depend on low-level modules
    # - Both should depend on abstractions
    #
    # Violations are detected when:
    # - Direct instantiation of concrete classes (ClassName.new)
    # - Hard-coded class references in method bodies
    # - No dependency injection used
    class DIPDetector < BaseDetector
      def default_config
        {
          enabled: true,
          max_concretions: 3,  # Max direct instantiations
          ignore_common: true  # Ignore common Ruby classes
        }
      end

      def detector_type
        :DIP
      end

      # Common Ruby classes that are OK to instantiate directly
      COMMON_CLASSES = %w[
        Array Hash String Integer Float Symbol
        Time Date DateTime
        File Dir
        Struct OpenStruct
        StringIO
        Mutex Thread Queue
        Set
        Range Regexp
        URI
        JSON YAML
        Logger
        BigDecimal
      ].freeze

      def analyze(class_info, file_path: nil)
        violations = []

        all_methods = (class_info.methods || []) + (class_info.class_methods || [])

        all_methods.each do |method_info|
          concretions = find_concretions(method_info)
          filtered = filter_common_classes(concretions)

          if filtered.count > @config[:max_concretions]
            score = calculate_score(filtered.count, @config[:max_concretions], @config[:max_concretions] * 2)

            violations << build_candidate(
              class_info,
              method_info: method_info,
              file_path: file_path,
              score: score,
              reason: "Method `#{method_info.name}` directly instantiates #{filtered.count} concrete classes: #{filtered.first(4).join(', ')}#{filtered.count > 4 ? '...' : ''}. Consider dependency injection.",
              context: method_info.body_source&.lines&.first(8)&.join
            )
          end
        end

        # Also check class-level instantiations
        class_concretions = filter_common_classes(class_info.instantiations || [])
        if class_concretions.uniq.count > @config[:max_concretions]
          score = calculate_score(class_concretions.uniq.count, @config[:max_concretions], @config[:max_concretions] * 2)

          violations << build_candidate(
            class_info,
            file_path: file_path,
            score: score,
            reason: "Class `#{class_info.name}` has high coupling with #{class_concretions.uniq.count} concrete classes. Consider using dependency injection.",
            context: "# Direct dependencies: #{class_concretions.uniq.first(5).join(', ')}"
          )
        end

        violations
      end

      private

      def find_concretions(method_info)
        method_info.instantiations || []
      end

      def filter_common_classes(classes)
        return classes unless @config[:ignore_common]

        classes.reject { |c| COMMON_CLASSES.include?(c.split('::').last) }
      end
    end
  end
end
