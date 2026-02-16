class RubyCodeParser
  module Detectors
    # SRPDetector detects Single Responsibility Principle violations
    #
    # Heuristics:
    # - Classes with too many methods (doing too much)
    # - Classes instantiating too many other classes (too many responsibilities)
    # - Classes with too many instance variables (managing too much state)
    class SRPDetector < BaseDetector
      def default_config
        {
          enabled: true,
          max_methods: 7,           # Max methods per class
          max_instantiations: 5,    # Max different classes instantiated
          max_instance_vars: 6,     # Max instance variables
          min_methods_to_check: 3   # Don't flag tiny classes
        }
      end

      def detector_type
        :SRP
      end

      def analyze(class_info, file_path: nil)
        violations = []

        # Skip very small classes
        return violations if class_info.method_count < @config[:min_methods_to_check]

        # Check method count
        if class_info.method_count > @config[:max_methods]
          violations << build_candidate(
            class_info,
            file_path: file_path,
            score: calculate_score(class_info.method_count, @config[:max_methods], @config[:max_methods] * 2),
            reason: "Class has #{class_info.method_count} methods (limit: #{@config[:max_methods]}). Consider splitting responsibilities.",
            context: "class #{class_info.name}\n  # #{class_info.method_count} methods defined\n  # Methods: #{class_info.methods.first(5).map(&:name).join(', ')}#{class_info.method_count > 5 ? ', ...' : ''}\nend"
          )
        end

        # Check instantiations (coupling)
        all_instantiations = collect_instantiations(class_info)
        unique_instantiations = all_instantiations.uniq

        if unique_instantiations.count > @config[:max_instantiations]
          violations << build_candidate(
            class_info,
            file_path: file_path,
            score: calculate_score(unique_instantiations.count, @config[:max_instantiations], @config[:max_instantiations] * 2),
            reason: "Class instantiates #{unique_instantiations.count} different classes (limit: #{@config[:max_instantiations]}). High coupling suggests multiple responsibilities.",
            context: "# Classes instantiated:\n# #{unique_instantiations.first(8).join(', ')}#{unique_instantiations.count > 8 ? ', ...' : ''}"
          )
        end

        # Check instance variable count
        ivar_count = class_info.instance_variables&.count || 0
        if ivar_count > @config[:max_instance_vars]
          violations << build_candidate(
            class_info,
            file_path: file_path,
            score: calculate_score(ivar_count, @config[:max_instance_vars], @config[:max_instance_vars] * 2),
            reason: "Class has #{ivar_count} instance variables (limit: #{@config[:max_instance_vars]}). Too much state suggests multiple responsibilities.",
            context: "# Instance variables: #{class_info.instance_variables.to_a.first(6).join(', ')}"
          )
        end

        violations
      end

      private

      def collect_instantiations(class_info)
        instantiations = class_info.instantiations&.dup || []
        
        (class_info.methods || []).each do |method|
          instantiations.concat(method.instantiations || [])
        end
        
        (class_info.class_methods || []).each do |method|
          instantiations.concat(method.instantiations || [])
        end

        instantiations
      end
    end
  end
end
