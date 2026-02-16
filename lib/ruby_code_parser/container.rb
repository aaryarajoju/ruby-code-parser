require 'dry-container'

class RubyCodeParser
  # Container provides dependency injection for the analysis pipeline
  #
  # This is optional - the Facade provides a simpler interface that
  # doesn't require manual container configuration.
  class Container
    extend Dry::Container::Mixin

    # Parser
    register 'parser', -> { RubyCodeParser::Parser.new }

    # Semantic Model Builder
    register 'semantic_builder', -> {
      RubyCodeParser::SemanticModelBuilder.new
    }

    # Detectors
    register 'detectors.srp', -> {
      RubyCodeParser::Detectors::SRPDetector.new
    }

    register 'detectors.law_of_demeter', -> {
      RubyCodeParser::Detectors::LawOfDemeterDetector.new
    }

    register 'detectors.information_expert', -> {
      RubyCodeParser::Detectors::InformationExpertDetector.new
    }

    register 'detectors.overuse_class_methods', -> {
      RubyCodeParser::Detectors::OveruseClassMethodsDetector.new
    }

    # Detector Pipeline with all detectors
    register 'detector_pipeline', -> {
      detectors = [
        self['detectors.srp'],
        self['detectors.law_of_demeter'],
        self['detectors.information_expert'],
        self['detectors.overuse_class_methods']
      ]
      RubyCodeParser::DetectorPipeline.new(detectors: detectors)
    }

    # ==========================================================================
    # AI Explanation Service (for LLM-powered validation)
    # ==========================================================================

    register 'ai.service', -> {
      config = RubyCodeParser.load_config
      llm_config = config.dig(:llm) || {}
      RubyCodeParser::Services::AIExplanationService.new(config: llm_config)
    }

    # ==========================================================================
    # Validation Strategies (with AI service)
    # ==========================================================================

    register 'strategies.validation.srp', -> {
      ai_service = self['ai.service']
      RubyCodeParser::Strategies::Validation::SRPValidationStrategy.new(ai_service: ai_service)
    }

    register 'strategies.validation.ocp', -> {
      ai_service = self['ai.service']
      RubyCodeParser::Strategies::Validation::OCPValidationStrategy.new(ai_service: ai_service)
    }

    register 'strategies.validation.lsp', -> {
      ai_service = self['ai.service']
      RubyCodeParser::Strategies::Validation::LSPValidationStrategy.new(ai_service: ai_service)
    }

    register 'strategies.validation.dip', -> {
      ai_service = self['ai.service']
      RubyCodeParser::Strategies::Validation::DIPValidationStrategy.new(ai_service: ai_service)
    }

    register 'strategies.validation.isp', -> {
      ai_service = self['ai.service']
      RubyCodeParser::Strategies::Validation::ISPValidationStrategy.new(ai_service: ai_service)
    }

    register 'strategies.validation.law_of_demeter', -> {
      ai_service = self['ai.service']
      RubyCodeParser::Strategies::Validation::LawOfDemeterValidationStrategy.new(ai_service: ai_service)
    }

    register 'strategies.validation.dry', -> {
      ai_service = self['ai.service']
      RubyCodeParser::Strategies::Validation::DRYValidationStrategy.new(ai_service: ai_service)
    }

    register 'strategies.validation.information_expert', -> {
      ai_service = self['ai.service']
      RubyCodeParser::Strategies::Validation::InformationExpertValidationStrategy.new(ai_service: ai_service)
    }

    register 'strategies.validation.encapsulation', -> {
      ai_service = self['ai.service']
      RubyCodeParser::Strategies::Validation::EncapsulationValidationStrategy.new(ai_service: ai_service)
    }

    register 'strategies.validation.overuse_class_methods', -> {
      ai_service = self['ai.service']
      RubyCodeParser::Strategies::Validation::OveruseClassMethodsValidationStrategy.new(ai_service: ai_service)
    }

    # Analyzer with all validation strategies
    register 'analyzer', -> {
      strategies = {
        SRP: self['strategies.validation.srp'],
        OCP: self['strategies.validation.ocp'],
        LSP: self['strategies.validation.lsp'],
        DIP: self['strategies.validation.dip'],
        ISP: self['strategies.validation.isp'],
        LAW_OF_DEMETER: self['strategies.validation.law_of_demeter'],
        DRY: self['strategies.validation.dry'],
        INFORMATION_EXPERT: self['strategies.validation.information_expert'],
        ENCAPSULATION: self['strategies.validation.encapsulation'],
        OVERUSE_CLASS_METHODS: self['strategies.validation.overuse_class_methods']
      }
      RubyCodeParser::Analyzer.new(validation_strategies: strategies)
    }

    # Reporter
    register 'reporter', -> { RubyCodeParser::Reporter.new }

    # Facade (convenience - uses above components)
    register 'facade', -> { RubyCodeParser::Facade.new }
  end
end
