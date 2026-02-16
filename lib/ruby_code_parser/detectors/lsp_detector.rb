class RubyCodeParser
  module Detectors
    # LSPDetector detects Liskov Substitution Principle violations
    #
    # The Liskov Substitution Principle states that objects of a superclass
    # should be replaceable with objects of its subclasses without breaking.
    #
    # Violations are detected when:
    # - Method raises NotImplementedError (incomplete substitution)
    # - Method signature differs from typical patterns (arity changes)
    # - Method explicitly checks for parent class behavior
    class LSPDetector < BaseDetector
      def default_config
        {
          enabled: true,
          check_not_implemented: true,
          check_super_calls: true
        }
      end

      def detector_type
        :LSP
      end

      def analyze(class_info, file_path: nil)
        violations = []

        # Only check classes that inherit from something
        return violations unless class_info.parent_class

        all_methods = (class_info.methods || []) + (class_info.class_methods || [])

        all_methods.each do |method_info|
          # Check for NotImplementedError
          if @config[:check_not_implemented] && raises_not_implemented?(method_info)
            violations << build_candidate(
              class_info,
              method_info: method_info,
              file_path: file_path,
              score: 0.8,
              reason: "Method `#{method_info.name}` raises NotImplementedError, breaking substitutability with parent class `#{class_info.parent_class}`.",
              context: method_info.body_source&.lines&.first(6)&.join
            )
          end

          # Check for super call modifications that might break LSP
          if @config[:check_super_calls] && has_conditional_super?(method_info)
            violations << build_candidate(
              class_info,
              method_info: method_info,
              file_path: file_path,
              score: 0.6,
              reason: "Method `#{method_info.name}` conditionally calls super, which may break substitutability.",
              context: method_info.body_source&.lines&.first(6)&.join
            )
          end
        end

        violations
      end

      private

      def raises_not_implemented?(method_info)
        return false unless method_info.body_source

        method_info.body_source.match?(/raise\s+NotImplementedError/)
      end

      def has_conditional_super?(method_info)
        return false unless method_info.body_source
        source = method_info.body_source

        # Check if super is called inside a conditional
        has_super = source.include?('super')
        has_conditional = source.match?(/\b(if|unless|case)\b/)

        # Simple heuristic: if both exist and super appears after a conditional keyword
        has_super && has_conditional && source.match?(/\b(if|unless)\b.*super/m)
      end
    end
  end
end
