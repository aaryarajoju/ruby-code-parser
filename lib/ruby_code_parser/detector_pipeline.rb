class RubyCodeParser
  # DetectorPipeline orchestrates running all enabled detectors
  #
  # It takes a semantic model (array of ClassInfo) and runs each detector,
  # collecting all violation candidates.
  class DetectorPipeline
    attr_reader :detectors, :config

    def initialize(detectors: [], config: {})
      @detectors = detectors
      @config = default_config.merge(config)
      @candidates = []
    end

    # Run all detectors on the semantic model
    # @param classes [Array<ClassInfo>] Semantic model classes
    # @param file_path [String] Path to file being analyzed
    # @return [Array<ViolationCandidate>] All detected violations
    def run(classes, file_path: nil)
      @candidates = []

      classes.each do |class_info|
        @detectors.each do |detector|
          next unless detector_enabled?(detector)

          begin
            violations = detector.analyze(class_info, file_path: file_path)
            @candidates.concat(violations) if violations
          rescue => e
            log "  [WARN] Detector #{detector.class.name} failed: #{e.message}"
          end
        end
      end

      # Persist candidates if configured
      persist_candidates if @config[:persist_candidates]

      @candidates
    end

    # Add a detector to the pipeline
    def add_detector(detector)
      @detectors << detector
    end

    # Get results (alias for compatibility)
    def result
      @candidates
    end

    private

    def default_config
      {
        persist_candidates: false,
        output_path: 'tmp/candidates.json',
        verbose: false
      }
    end

    def detector_enabled?(detector)
      return true unless detector.respond_to?(:enabled?)
      detector.enabled?
    end

    def persist_candidates
      return if @candidates.empty?

      require 'json'
      require 'fileutils'

      FileUtils.mkdir_p(File.dirname(@config[:output_path]))
      
      data = @candidates.map(&:to_h)
      File.write(@config[:output_path], JSON.pretty_generate(data))
      
      log "  Persisted #{@candidates.count} candidates to #{@config[:output_path]}"
    end

    def log(message)
      puts message if @config[:verbose]
    end
  end
end
