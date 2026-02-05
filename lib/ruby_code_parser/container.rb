require 'dry-container'

class RubyCodeParser
  class Container
    extend Dry::Container::Mixin

    class << self
      def register_once(key, *args, &block)
        return if key?(key)

        register(key, *args, &block)
      end
    end

    register_once 'llm.client', lambda {
      api_key = ENV['OPENAI_API_KEY']
      if api_key && !api_key.empty?
        begin
          require 'ruby/openai'
          OpenAI::Client.new(access_token: api_key)
        rescue LoadError
          RubyCodeParser::NullLLMClient.new
        end
      else
        RubyCodeParser::NullLLMClient.new
      end
    }

    register_once 'strategies.type.llm', lambda {
      RubyCodeParser::Strategies::TypeInference::LLMTypeInferenceStrategy.new(
        llm_client: self['llm.client']
      )
    }

    register_once 'parser', -> { RubyCodeParser::ParserService.new }

    register_once 'semantic.builder', lambda {
      RubyCodeParser::SemanticModelBuilder.new(type_strategy: self['strategies.type.llm'])
    }

    register 'detectors', lambda {
      [
        RubyCodeParser::Detectors::SRPDetector.new(name: :srp, config: { max_methods: 4, max_instantiations: 1 }),
        RubyCodeParser::Detectors::OCPDetector.new(name: :ocp, config: { max_conditionals: 0 }),
        RubyCodeParser::Detectors::LSPDetector.new(name: :lsp),
        RubyCodeParser::Detectors::DIPDetector.new(name: :dip, config: { max_concretions: 0 }),
        RubyCodeParser::Detectors::ISPDetector.new(name: :isp, config: { max_interface_methods: 4 }),
        RubyCodeParser::Detectors::LawOfDemeterDetector.new(name: :law_of_demeter, config: { max_chain: 2 }),
        RubyCodeParser::Detectors::DRYDetector.new(name: :dry, config: { min_duplicates: 2, max_reports: 10 }),
        RubyCodeParser::Detectors::InformationExpertDetector.new(name: :information_expert, config: { min_external_calls: 2, tolerance: 0 }),
        RubyCodeParser::Detectors::EncapsulationDetector.new(name: :encapsulation, config: { max_attr_accessors: 1, max_public_ratio: 0.6, min_methods: 3 }),
        RubyCodeParser::Detectors::OveruseClassMethodsDetector.new(name: :overuse_class_methods, config: { min_class_methods: 2, max_instance_methods: 0 })
      ]
    }

    register_once 'detector.pipeline', lambda {
      RubyCodeParser::DetectorPipeline.new(detectors: self['detectors'])
    }

    register_once 'prompt_strategies', lambda {
      {
        srp: RubyCodeParser::Strategies::Validation::ChainOfThoughtPromptStrategy.new(principle: 'SRP'),
        ocp: RubyCodeParser::Strategies::Validation::EnsemblePromptStrategy.new(principle: 'OCP'),
        lsp: RubyCodeParser::Strategies::Validation::ChainOfThoughtPromptStrategy.new(principle: 'LSP'),
        dip: RubyCodeParser::Strategies::Validation::ExampleBasedPromptStrategy.new(principle: 'DIP'),
        isp: RubyCodeParser::Strategies::Validation::ExampleBasedPromptStrategy.new(principle: 'ISP'),
        law_of_demeter: RubyCodeParser::Strategies::Validation::ChainOfThoughtPromptStrategy.new(principle: 'Law of Demeter'),
        dry: RubyCodeParser::Strategies::Validation::EnsemblePromptStrategy.new(principle: 'DRY'),
        information_expert: RubyCodeParser::Strategies::Validation::ChainOfThoughtPromptStrategy.new(principle: 'Information Expert'),
        encapsulation: RubyCodeParser::Strategies::Validation::ExampleBasedPromptStrategy.new(principle: 'Encapsulation'),
        overuse_class_methods: RubyCodeParser::Strategies::Validation::EnsemblePromptStrategy.new(principle: 'Overuse of Class Methods'),
        default: RubyCodeParser::Strategies::Validation::ChainOfThoughtPromptStrategy.new(principle: 'design')
      }
    }

    register_once 'analyzer', lambda {
      RubyCodeParser::ViolationAnalyzer.new(
        llm_client: self['llm.client'],
        strategy_map: self['prompt_strategies']
      )
    }

    register_once 'reporter', -> { RubyCodeParser::ReportService.new }
  end
end
