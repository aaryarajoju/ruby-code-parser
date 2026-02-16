# frozen_string_literal: true

require_relative 'base_validation_strategy'

class RubyCodeParser
  module Strategies
    module Validation
      # Validation strategy for Single Responsibility Principle (SRP)
      class SRPValidationStrategy < BaseValidationStrategy
        @principle_type = :srp

        # SRP validation uses the base AI validation logic
        # The heuristic check is already built into the detector's score
      end
    end
  end
end
