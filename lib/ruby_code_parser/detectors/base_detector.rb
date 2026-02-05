require_relative '../data_models'
require_relative '../support/text_metrics'

class RubyCodeParser
  module Detectors
    class BaseDetector
      attr_reader :name, :config

      def initialize(name:, config: {})
        @name = name
        @config = default_config.merge(config)
      end

      def run(semantic_model)
        @semantic_model = semantic_model
        semantic_model.each_class.flat_map { |class_info| analyze(class_info) }.compact
      end

      protected

      def analyze(_class_info)
        []
      end

      def build_candidate(class_info, score:, reason:, line: class_info.range[:start_line], context: nil)
        ViolationCandidate.new(
          type: name,
          file: class_info.file_path,
          constant: class_info.name,
          score: score,
          reason: reason,
          location: { line: line },
          context: context || class_info.source.lines.first(8).join.strip
        )
      end

      def parent_info(class_info)
        return nil unless class_info.superclass

        @semantic_model.fetch_class(class_info.superclass)
      end

      def default_config
        {}
      end
    end
  end
end
