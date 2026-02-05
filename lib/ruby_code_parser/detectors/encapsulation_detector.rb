require_relative 'base_detector'

class RubyCodeParser
  module Detectors
    class EncapsulationDetector < BaseDetector
      private

      def default_config
        { max_attr_accessors: 3, max_public_ratio: 0.85, min_methods: 5 }
      end

      def analyze(class_info)
        violations = []

        if class_info.attr_accessor_count > config[:max_attr_accessors]
          score = [0.6 + (class_info.attr_accessor_count - config[:max_attr_accessors]) * 0.1, 1.0].min
          reason = "Uses #{class_info.attr_accessor_count} attr_accessor macros; leaks internal state."
          violations << build_candidate(class_info, score: score, reason: reason)
        end

        if class_info.total_methods >= config[:min_methods]
          ratio = class_info.public_method_count.to_f / class_info.total_methods
          if ratio > config[:max_public_ratio]
            score = [ratio, 1.0].min
            reason = "Has #{(ratio * 100).round(1)}% public methods (limit: #{(config[:max_public_ratio] * 100).round(1)}%)."
            violations << build_candidate(class_info, score: score, reason: reason)
          end
        end

        violations
      end
    end
  end
end
