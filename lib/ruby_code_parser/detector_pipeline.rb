require 'json'
require 'fileutils'

class RubyCodeParser
  class DetectorPipeline
    def initialize(detectors:, output_path: File.join('tmp', 'candidates.json'))
      @detectors = detectors
      @output_path = output_path
    end

    def run(semantic_model)
      candidates = @detectors.flat_map { |detector| detector.run(semantic_model) }
      persist_candidates(candidates)
      candidates
    end

    private

    def persist_candidates(candidates)
      FileUtils.mkdir_p(File.dirname(@output_path))
      File.write(@output_path, JSON.pretty_generate(candidates.map(&:to_h)))
    rescue Errno::EACCES => e
      warn "[DetectorPipeline] Unable to write candidates file: #{e.message}"
    end
  end
end
