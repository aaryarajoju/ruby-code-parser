require_relative 'base_detector'

class RubyCodeParser
  module Detectors
    class SRPDetector < BaseDetector
      private

      def default_config
        { max_methods: 7, max_instantiations: 5 }
      end

      def analyze(class_info)
        return [] if class_info.type == :module

        violations = []

        if class_info.total_methods >= config[:max_methods]
          score = [class_info.total_methods.to_f / config[:max_methods], 1.0].min
          reason = "Class exposes #{class_info.total_methods} methods (limit: #{config[:max_methods]})."
          violations << build_candidate(class_info, score: score, reason: reason)
        end

        direct_inits = class_info.instantiations.values.sum
        if direct_inits > config[:max_instantiations]
          score = [direct_inits.to_f / config[:max_instantiations], 1.0].min
          reason = "Class directly instantiates #{direct_inits} collaborators."
          violations << build_candidate(class_info, score: score, reason: reason)
        end

        violations
      end
    end
  end
end
