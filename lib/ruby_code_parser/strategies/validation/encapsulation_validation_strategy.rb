# frozen_string_literal: true

require_relative 'base_validation_strategy'

class RubyCodeParser
  module Strategies
    module Validation
      # Validation strategy for Encapsulation principle
      class EncapsulationValidationStrategy < BaseValidationStrategy
        @principle_type = :encapsulation
      end
    end
  end
end
