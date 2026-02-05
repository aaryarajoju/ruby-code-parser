require_relative 'base_detector'

class RubyCodeParser
  module Detectors
    class DIPDetector < BaseDetector
      private

      def default_config
        { max_concretions: 2 }
      end

      def analyze(class_info)
        direct_news = class_info.instantiations.reject { |const, _| const.start_with?('I') }
        count = direct_news.values.sum
        return [] if count <= config[:max_concretions]

        constructor = class_info.method_infos.find { |method| method.name == 'initialize' }
        arity = constructor&.arity.to_i
        if arity.positive?
          score = [count.to_f / (config[:max_concretions] + arity), 1.0].min
        else
          score = [0.7 + count * 0.05, 1.0].min
        end

        reason = "Directly instantiates #{count} concrete collaborators; prefer dependency injection."
        [build_candidate(class_info, score: score, reason: reason)]
      end
    end
  end
end
