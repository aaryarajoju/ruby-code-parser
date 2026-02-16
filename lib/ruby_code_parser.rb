# Ruby Code Parser - Design Principles Analyzer
#
# A modular static analysis pipeline for Ruby codebases that detects
# violations of design principles (SOLID, DRY, Law of Demeter, etc.)
#
# Key Components:
# - Parser Layer: Wraps syntax_tree for AST generation
# - Semantic Layer: Enriches AST with semantic metadata (ClassInfo, MethodInfo)
# - Detector Layer: Rule-specific violation detection (SRP, LoD, etc.)
# - Analyzer Layer: Heuristic-based validation (LLM optional)
# - Reporter Layer: Multi-format report generation
# - Services Layer: GitHub integration and PR analysis

# Load required gems
require 'syntax_tree'

# Optional: OpenAI for LLM-based analysis (not required for basic functionality)
begin
  require 'ruby-openai'
rescue LoadError
  # OpenAI gem is optional - heuristic-only mode will be used
end

# 1. Data models (must be loaded first)
require_relative 'ruby_code_parser/data_models'

# 2. Support utilities
require_relative 'ruby_code_parser/support/text_metrics'

# 3. Core components
require_relative 'ruby_code_parser/parser'
require_relative 'ruby_code_parser/semantic_model_builder'
require_relative 'ruby_code_parser/detector_pipeline'
require_relative 'ruby_code_parser/analyzer'

# 4. Detectors (all 10 design principles)
require_relative 'ruby_code_parser/detectors/base_detector'
require_relative 'ruby_code_parser/detectors/srp_detector'
require_relative 'ruby_code_parser/detectors/ocp_detector'
require_relative 'ruby_code_parser/detectors/lsp_detector'
require_relative 'ruby_code_parser/detectors/isp_detector'
require_relative 'ruby_code_parser/detectors/dip_detector'
require_relative 'ruby_code_parser/detectors/law_of_demeter_detector'
require_relative 'ruby_code_parser/detectors/dry_detector'
require_relative 'ruby_code_parser/detectors/information_expert_detector'
require_relative 'ruby_code_parser/detectors/encapsulation_detector'
require_relative 'ruby_code_parser/detectors/overuse_class_methods_detector'

# 5. Strategies
require_relative 'ruby_code_parser/strategies/type_inference/llm_type_strategy'

# Validation strategies (AI-based)
require_relative 'ruby_code_parser/strategies/validation/base_validation_strategy'
require_relative 'ruby_code_parser/strategies/validation/heuristic_validation_strategy'
require_relative 'ruby_code_parser/strategies/validation/srp_validation_strategy'
require_relative 'ruby_code_parser/strategies/validation/ocp_validation_strategy'
require_relative 'ruby_code_parser/strategies/validation/lsp_validation_strategy'
require_relative 'ruby_code_parser/strategies/validation/dip_validation_strategy'
require_relative 'ruby_code_parser/strategies/validation/isp_validation_strategy'
require_relative 'ruby_code_parser/strategies/validation/law_of_demeter_validation_strategy'
require_relative 'ruby_code_parser/strategies/validation/dry_validation_strategy'
require_relative 'ruby_code_parser/strategies/validation/information_expert_validation_strategy'
require_relative 'ruby_code_parser/strategies/validation/encapsulation_validation_strategy'
require_relative 'ruby_code_parser/strategies/validation/overuse_class_methods_validation_strategy'

# Prompts for AI validation
require_relative 'ruby_code_parser/strategies/prompts/prompt_templates'

# 6. Facade (must be after components it uses)
require_relative 'ruby_code_parser/facade'

# 7. Configuration
require_relative 'ruby_code_parser/config'

# 8. Reporter
require_relative 'ruby_code_parser/reporter'

# 9. Services (for PR analysis)
require_relative 'ruby_code_parser/services/github_service'
require_relative 'ruby_code_parser/services/diff_analyzer'
require_relative 'ruby_code_parser/services/ai_explanation_service'
require_relative 'ruby_code_parser/services/llm_file_analyzer'
require_relative 'ruby_code_parser/services/pull_request_analyzer'

# 10. PR Report generation
require_relative 'ruby_code_parser/reporters/pr_report_formatter'
require_relative 'ruby_code_parser/reporters/pr_report_service'

# Module-level convenience methods
class RubyCodeParser
  class << self
    # Analyze one or more Ruby files
    # @param paths [String, Array<String>] File path(s) to analyze
    # @param config [Hash] Optional configuration
    # @return [Array<ValidatedViolation>] Detected violations
    def analyze(paths, config: {})
      paths = [paths] unless paths.is_a?(Array)
      facade = Facade.new(config: config)

      paths.flat_map do |path|
        if File.directory?(path)
          Dir.glob(File.join(path, '**', '*.rb')).flat_map do |file|
            facade.run_analysis(file)
          end
        else
          facade.run_analysis(path)
        end
      end
    end

    # Analyze a pull request
    # @param pr_url [String] GitHub PR URL
    # @param config [Hash] Optional configuration overrides
    # @return [Services::PullRequestAnalyzer::PRAnalysisResult]
    def analyze_pr(pr_url, config: {})
      github_service = Services::GitHubService.new
      diff_analyzer = Services::DiffAnalyzer.new
      facade = Facade.new(config: config)

      analyzer = Services::PullRequestAnalyzer.new(
        github_service: github_service,
        diff_analyzer: diff_analyzer,
        facade: facade,
        config: config
      )

      analyzer.analyze_by_url(pr_url)
    end

    # Analyze a pull request and generate reports
    # @param pr_url [String] GitHub PR URL
    # @param output_dir [String] Report output directory
    # @param formats [Array<String>] Output formats (json, md, html)
    # @return [Hash] Paths to generated reports
    def analyze_pr_with_report(pr_url, output_dir: 'reports', formats: %w[json md html])
      result = analyze_pr(pr_url)

      report_service = Reporters::PRReportService.new(
        config: {
          output_dir: output_dir,
          formats: formats,
          verbose: true
        }
      )
      report_service.generate(result, output_dir: output_dir)
    end

    # Load configuration from file
    # @param path [String] Path to config file (YAML or JSON)
    # @return [Config] Configuration object
    def load_config(path = nil)
      Config.new(config_file: path)
    end

    # Get version
    def version
      '1.0.0'
    end
  end
end
