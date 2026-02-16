# frozen_string_literal: true

require_relative 'base_validation_strategy'

class RubyCodeParser
  module Strategies
    module Validation
      # Validation strategy for Dependency Inversion Principle (DIP)
      class DIPValidationStrategy < BaseValidationStrategy
        @principle_type = :dip
      end
    end
  end
end
