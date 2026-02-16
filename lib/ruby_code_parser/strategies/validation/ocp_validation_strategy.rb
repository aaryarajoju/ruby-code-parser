# frozen_string_literal: true

require_relative 'base_validation_strategy'

class RubyCodeParser
  module Strategies
    module Validation
      # Validation strategy for Open/Closed Principle (OCP)
      class OCPValidationStrategy < BaseValidationStrategy
        @principle_type = :ocp
      end
    end
  end
end
