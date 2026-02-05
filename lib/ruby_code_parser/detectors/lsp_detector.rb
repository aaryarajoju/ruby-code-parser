require_relative 'base_detector'

class RubyCodeParser
  module Detectors
    class LSPDetector < BaseDetector
      private

      def analyze(class_info)
        parent = parent_info(class_info)
        return [] unless parent

        parent_signatures = parent.method_infos.each_with_object({}) do |method, memo|
          memo[method.name] = method.arity
        end

        violations = []

        class_info.method_infos.each do |method|
          expected_arity = parent_signatures[method.name]
          next if expected_arity.nil?
          next if expected_arity == method.arity

          score = 0.6 + (expected_arity - method.arity).abs * 0.1
          reason = "Overrides `#{method.name}` with arity #{method.arity}, parent expects #{expected_arity}."
          violations << build_candidate(
            class_info,
            score: [score, 1.0].min,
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
