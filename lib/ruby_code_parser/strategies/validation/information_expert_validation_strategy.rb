# frozen_string_literal: true

require_relative 'base_validation_strategy'

class RubyCodeParser
  module Strategies
    module Validation
      # Validation strategy for Information Expert principle
      class InformationExpertValidationStrategy < BaseValidationStrategy
        @principle_type = :information_expert
      end
    end
  end
end
