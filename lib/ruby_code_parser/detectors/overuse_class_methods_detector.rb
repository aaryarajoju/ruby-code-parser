require_relative 'base_detector'

class RubyCodeParser
  module Detectors
    class OveruseClassMethodsDetector < BaseDetector
      private

      def default_config
        { min_class_methods: 4, max_instance_methods: 1 }
      end

      def analyze(class_info)
        return [] if class_info.class_method_count < config[:min_class_methods]
        return [] if class_info.instance_method_count > config[:max_instance_methods]

        ratio = class_info.class_method_count.to_f / (class_info.instance_method_count + 1)
        score = [0.5 + ratio * 0.1, 1.0].min
        reason = "Defines #{class_info.class_method_count} class methods and #{class_info.instance_method_count} instance method(s); consider instance state."

        [build_candidate(class_info, score: score, reason: reason)]
      end
    end
  end
end
