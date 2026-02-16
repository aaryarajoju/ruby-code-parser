class RubyCodeParser
  module Detectors
    # InformationExpertDetector detects Information Expert principle violations
    #
    # The Information Expert principle states that responsibility should be
    # assigned to the class that has the information needed to fulfill it.
    #
    # Violations occur when a method:
    # - Accesses external state more than local state (feature envy)
    # - Manipulates another object's data extensively
    class InformationExpertDetector < BaseDetector
      def default_config
        {
          enabled: true,
          min_external_calls: 4,     # Min external accesses to flag
          external_to_local_ratio: 2.0,  # External calls should not exceed 2x local
          tolerance: 1               # Small tolerance before flagging
        }
      end

      def detector_type
        :INFORMATION_EXPERT
      end

      def analyze(class_info, file_path: nil)
        violations = []

        all_methods = (class_info.methods || []) + (class_info.class_methods || [])

        all_methods.each do |method_info|
          violation = check_method(class_info, method_info, file_path)
          violations << violation if violation
        end

        violations
      end

      private

      def check_method(class_info, method_info, file_path)
        external_count = method_info.external_access_count
        local_count = method_info.local_access_count + @config[:tolerance]

        # Skip if not enough external calls to matter
        return nil if external_count < @config[:min_external_calls]

        # Check if external accesses dominate local accesses
        return nil if local_count > 0 && (external_count.to_f / local_count) <= @config[:external_to_local_ratio]

        # This method is manipulating external state more than its own
        score = calculate_score(external_count, @config[:min_external_calls], @config[:min_external_calls] * 3)

        build_candidate(
          class_info,
          method_info: method_info,
          file_path: file_path,
          score: score,
          reason: "Method `#{method_info.name}` manipulates external state #{external_count} times vs #{local_count - @config[:tolerance]} local accesses.",
          context: method_info.body_source&.lines&.first(6)&.join || "def #{method_info.name}"
        )
      end
    end
  end
end
