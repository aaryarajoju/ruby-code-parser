require_relative 'base_detector'
require_relative '../support/text_metrics'

class RubyCodeParser
  module Detectors
    class InformationExpertDetector < BaseDetector
      private

      def default_config
        { min_external_calls: 4, tolerance: 1 }
      end

      def analyze(class_info)
        violations = []

        class_info.method_infos.each do |method|
          distribution = RubyCodeParser::Support::TextMetrics.information_distribution(method.body_source)
          next if distribution[:external] < config[:min_external_calls]
          next unless distribution[:external] > distribution[:ivar] + config[:tolerance]

          score = [0.5 + (distribution[:external] - distribution[:ivar]) * 0.05, 1.0].min
          reason = "Method `#{method.name}` manipulates external state #{distribution[:external]} times vs #{distribution[:ivar]} local accesses."
          violations << build_candidate(
            class_info,
            score: score,
            reason: reason,
            line: method.line,
            context: method.body_source.lines.first(6).join.strip
          )
        end

        violations
      end
    end
  end
end
