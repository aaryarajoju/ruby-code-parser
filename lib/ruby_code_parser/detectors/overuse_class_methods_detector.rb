class RubyCodeParser
  module Detectors
    # OveruseClassMethodsDetector detects overuse of class methods
    #
    # Good OO design generally prefers instance methods over class methods.
    # Class methods are appropriate for:
    # - Factory methods
    # - Utility/helper functions
    # - Configuration
    #
    # But overuse suggests procedural design rather than OO design.
    class OveruseClassMethodsDetector < BaseDetector
      def default_config
        {
          enabled: true,
          min_class_methods: 4,      # Min class methods to flag
          max_instance_methods: 1,   # If few instance methods, it's suspicious
          class_to_instance_ratio: 3.0  # Class methods should not exceed 3x instance
        }
      end

      def detector_type
        :OVERUSE_CLASS_METHODS
      end

      def analyze(class_info, file_path: nil)
        violations = []

        class_method_count = class_info.class_method_count
        instance_method_count = class_info.instance_method_count

        # Skip if not enough class methods
        return violations if class_method_count < @config[:min_class_methods]

        # Check if mostly class methods with few instance methods
        if instance_method_count <= @config[:max_instance_methods]
          score = calculate_score(class_method_count, @config[:min_class_methods], @config[:min_class_methods] * 2)

          violations << build_candidate(
            class_info,
            file_path: file_path,
            score: score,
            reason: "Class has #{class_method_count} class methods but only #{instance_method_count} instance method(s). Consider using instance methods for better OO design.",
            context: build_context(class_info)
          )
          return violations
        end

        # Check ratio of class to instance methods
        ratio = class_method_count.to_f / [instance_method_count, 1].max
        if ratio > @config[:class_to_instance_ratio]
          score = calculate_score(ratio, @config[:class_to_instance_ratio], @config[:class_to_instance_ratio] * 2)

          violations << build_candidate(
            class_info,
            file_path: file_path,
            score: score,
            reason: "Class has high ratio of class methods (#{class_method_count}) to instance methods (#{instance_method_count}). Ratio: #{ratio.round(1)}:1",
            context: build_context(class_info)
          )
        end

        violations
      end

      private

      def build_context(class_info)
        class_methods = class_info.class_methods || []
        instance_methods = class_info.methods || []

        context = "class #{class_info.name}\n"
        context += "  # Class methods (#{class_methods.count}):\n"
        class_methods.first(5).each { |m| context += "  #   def self.#{m.name}\n" }
        context += "  #   ... #{class_methods.count - 5} more\n" if class_methods.count > 5
        
        context += "  # Instance methods (#{instance_methods.count}):\n"
        instance_methods.first(3).each { |m| context += "  #   def #{m.name}\n" }
        context += "end"

        context
      end
    end
  end
end
