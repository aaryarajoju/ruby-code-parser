require_relative 'base_detector'
require_relative '../support/text_metrics'

class RubyCodeParser
  module Detectors
    class DRYDetector < BaseDetector
      def run(semantic_model)
        buckets = Hash.new { |hash, key| hash[key] = [] }

        semantic_model.each_class do |class_info|
          class_info.method_infos.each do |method|
            next if method.body_source.strip.length < 10

            buckets[method.structural_hash] << [class_info, method]
          end
        end

        buckets.values.flat_map do |entries|
          next [] if entries.length < default_config[:min_duplicates]

          entries.first(default_config[:max_reports]).map do |class_info, method|
            reason = "Method `#{method.name}` duplicates #{entries.length - 1} other implementation(s)."
            build_candidate(
              class_info,
              score: [0.6 + (entries.length * 0.1), 1.0].min,
              reason: reason,
              line: method.line,
              context: method.body_source.lines.first(6).join.strip
            )
          end
        end.compact
      end

      private

      def default_config
        { min_duplicates: 2, max_reports: 3 }
      end
    end
  end
end
