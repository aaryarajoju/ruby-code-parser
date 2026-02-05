require_relative 'base_detector'
require_relative '../support/text_metrics'

class RubyCodeParser
  module Detectors
    class LawOfDemeterDetector < BaseDetector
      private

      def default_config
        { max_chain: 3 }
      end

      def analyze(class_info)
        violations = []

        class_info.method_infos.each do |method|
          long_chain = method.call_chain_lengths.find { |length| length >= config[:max_chain] }
          next unless long_chain

          score = [0.5 + (long_chain - config[:max_chain]) * 0.1, 1.0].min
          reason = "Method `#{method.name}` contains a call chain of length #{long_chain}."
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
