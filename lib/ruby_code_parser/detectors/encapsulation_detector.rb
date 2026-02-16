class RubyCodeParser
  module Detectors
    # EncapsulationDetector detects encapsulation violations
    #
    # Good encapsulation means:
    # - Internal state is hidden
    # - Access is through well-defined interfaces
    # - Implementation details are not exposed
    #
    # Violations are detected when:
    # - Too many attr_accessor declarations (exposing mutable state)
    # - High ratio of public to private methods
    # - Direct instance variable access from outside
    class EncapsulationDetector < BaseDetector
      def default_config
        {
          enabled: true,
          max_attr_accessors: 3,   # Max attr_accessor declarations
          max_public_ratio: 0.85,  # Max ratio of public methods
          min_methods: 5           # Minimum methods to check ratio
        }
      end

      def detector_type
        :ENCAPSULATION
      end

      def analyze(class_info, file_path: nil)
        violations = []

        # Check attr_accessor count (mutable state exposure)
        accessor_count = class_info.attr_accessors&.count || 0

        if accessor_count > @config[:max_attr_accessors]
          score = calculate_score(accessor_count, @config[:max_attr_accessors], @config[:max_attr_accessors] * 2)

          violations << build_candidate(
            class_info,
            file_path: file_path,
            score: score,
            reason: "Class `#{class_info.name}` has #{accessor_count} attr_accessor declarations (limit: #{@config[:max_attr_accessors]}). Consider using attr_reader or explicit methods.",
            context: "# attr_accessors: #{(class_info.attr_accessors || []).first(5).join(', ')}"
          )
        end

        # Check public method ratio (only for classes with enough methods)
        if class_info.method_count >= @config[:min_methods]
          public_ratio = class_info.public_method_ratio

          if public_ratio > @config[:max_public_ratio]
            score = calculate_score(public_ratio, @config[:max_public_ratio], 1.0)

            violations << build_candidate(
              class_info,
              file_path: file_path,
              score: score,
              reason: "Class `#{class_info.name}` has #{(public_ratio * 100).round}% public methods (#{class_info.public_methods.count}/#{class_info.method_count}). Consider making some methods private.",
              context: build_visibility_context(class_info)
            )
          end
        end

        # Check for excessive attr_reader + attr_writer (could be attr_accessor abuse)
        reader_writer_count = (class_info.attr_readers&.count || 0) + (class_info.attr_writers&.count || 0)
        if reader_writer_count > @config[:max_attr_accessors] * 2
          score = calculate_score(reader_writer_count, @config[:max_attr_accessors] * 2, @config[:max_attr_accessors] * 4)

          violations << build_candidate(
            class_info,
            file_path: file_path,
            score: score,
            reason: "Class `#{class_info.name}` has #{reader_writer_count} attribute declarations. Consider if all need to be exposed.",
            context: "# attr_reader: #{(class_info.attr_readers || []).count}, attr_writer: #{(class_info.attr_writers || []).count}"
          )
        end

        violations
      end

      private

      def build_visibility_context(class_info)
        public_methods = class_info.public_methods
        private_methods = (class_info.methods || []).select { |m| m.visibility == :private }

        context = "class #{class_info.name}\n"
        context += "  # Public (#{public_methods.count}): #{public_methods.first(4).map(&:name).join(', ')}\n"
        context += "  # Private (#{private_methods.count}): #{private_methods.first(4).map(&:name).join(', ')}\n"
        context += "end"

        context
      end
    end
  end
end
