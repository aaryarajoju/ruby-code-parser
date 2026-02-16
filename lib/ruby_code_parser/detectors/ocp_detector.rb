class RubyCodeParser
  module Detectors
    # OCPDetector detects Open/Closed Principle violations
    #
    # The Open/Closed Principle states that software entities should be
    # open for extension but closed for modification.
    #
    # Violations are detected when:
    # - Type-checking conditionals (is_a?, kind_of?, instance_of?, class ==)
    # - Case statements switching on object type
    # - Multiple if/elsif chains checking types
    class OCPDetector < BaseDetector
      def default_config
        {
          enabled: true,
          max_type_checks: 2  # Max type-checking conditionals before flagging
        }
      end

      def detector_type
        :OCP
      end

      def analyze(class_info, file_path: nil)
        violations = []

        all_methods = (class_info.methods || []) + (class_info.class_methods || [])

        all_methods.each do |method_info|
          type_checks = count_type_checks(method_info.body_source)

          if type_checks > @config[:max_type_checks]
            score = calculate_score(type_checks, @config[:max_type_checks], @config[:max_type_checks] * 3)

            violations << build_candidate(
              class_info,
              method_info: method_info,
              file_path: file_path,
              score: score,
              reason: "Method `#{method_info.name}` has #{type_checks} type-checking conditionals. Consider using polymorphism instead.",
              context: method_info.body_source&.lines&.first(8)&.join
            )
          end
        end

        violations
      end

      private

      def count_type_checks(source)
        return 0 if source.nil? || source.empty?

        count = 0

        # Type checking methods
        count += source.scan(/\.(is_a\?|kind_of\?|instance_of\?)/).count

        # Class comparison
        count += source.scan(/\.class\s*==/).count

        # Case statements on class/type
        count += source.scan(/case\s+\w+\.class/).count
        count += source.scan(/when\s+[A-Z][a-zA-Z]+\s*$/).count

        # respond_to? checks (often indicate type switching)
        count += source.scan(/\.respond_to\?\s*\(?\s*:/).count

        count
      end
    end
  end
end
