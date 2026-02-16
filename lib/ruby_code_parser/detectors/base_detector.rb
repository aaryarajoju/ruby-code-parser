class RubyCodeParser
  module Detectors
    # BaseDetector is the abstract base class for all design principle detectors
    #
    # Subclasses must implement:
    #   - analyze(class_info, file_path:) -> Array<ViolationCandidate>
    #
    # Subclasses may override:
    #   - default_config -> Hash of default configuration
    #   - detector_type -> Symbol identifying the detector
    class BaseDetector
      attr_reader :config, :name

      def initialize(config: {}, name: nil)
        @name = name || self.class.name.split('::').last.gsub('Detector', '').upcase.to_sym
        @config = default_config.merge(config)
      end

      # Analyze a class for violations
      # @param class_info [ClassInfo] The class to analyze
      # @param file_path [String] Path to the file
      # @return [Array<ViolationCandidate>] Detected violations
      def analyze(class_info, file_path: nil)
        raise NotImplementedError, "Subclass must implement #analyze"
      end

      # Default configuration for this detector
      def default_config
        { enabled: true }
      end

      # The type identifier for violations from this detector
      def detector_type
        @name
      end

      # Whether this detector is enabled
      def enabled?
        @config[:enabled] != false
      end

      protected

      # Helper to build a ViolationCandidate
      def build_candidate(class_info, method_info: nil, file_path: nil, score:, reason:, context: nil)
        ViolationCandidate.new(
          type: detector_type,
          file_path: file_path || class_info.file_path,
          class_name: class_info.name,
          method_name: method_info&.name,
          line_number: method_info&.line_number || class_info.line_number,
          score: score,
          reason: reason,
          context: context || extract_context(class_info, method_info),
          metadata: {
            detector: self.class.name,
            config: @config
          }
        )
      end

      # Extract code context for display
      def extract_context(class_info, method_info = nil)
        if method_info&.body_source
          # Limit context to first 6 lines
          method_info.body_source.lines.first(6).join
        else
          "class #{class_info.name}"
        end
      end

      # Calculate a normalized score based on how far over threshold
      def calculate_score(value, threshold, max_value = nil)
        return 0.0 if value <= threshold
        
        max_value ||= threshold * 3
        excess = value - threshold
        max_excess = max_value - threshold
        
        base_score = 0.5 + (0.5 * (excess.to_f / max_excess))
        [base_score, 1.0].min
      end
    end
  end
end
