require_relative 'base_detector'
require_relative '../support/text_metrics'

class RubyCodeParser
  module Detectors
    class OCPDetector < BaseDetector
      private

      def default_config
        { max_conditionals: 1 }
      end

      def analyze(class_info)
        count = RubyCodeParser::Support::TextMetrics.conditional_dispatch_count(class_info.source)
        return [] if count <= config[:max_conditionals]

        score = [count.to_f / (config[:max_conditionals] + 1), 1.0].min
        reason = "Uses #{count} type-checking conditional(s); prefer polymorphism."

        [build_candidate(class_info, score: score, reason: reason)]
      end
    end
  end
end
