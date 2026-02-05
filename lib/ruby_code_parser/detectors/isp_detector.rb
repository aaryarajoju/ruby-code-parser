require_relative 'base_detector'

class RubyCodeParser
  module Detectors
    class ISPDetector < BaseDetector
      private

      def default_config
        { max_interface_methods: 6 }
      end

      def analyze(class_info)
        return [] unless class_info.type == :module

        return [] if class_info.total_methods <= config[:max_interface_methods]

        score = [class_info.total_methods.to_f / config[:max_interface_methods], 1.0].min
        reason = "Module exposes #{class_info.total_methods} methods; split into focused interfaces."

        [build_candidate(class_info, score: score, reason: reason)]
      end
    end
  end
end
