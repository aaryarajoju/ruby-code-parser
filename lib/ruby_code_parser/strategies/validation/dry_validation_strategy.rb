# frozen_string_literal: true

require_relative 'base_validation_strategy'

class RubyCodeParser
  module Strategies
    module Validation
      # Validation strategy for Don't Repeat Yourself (DRY)
      class DRYValidationStrategy < BaseValidationStrategy
        @principle_type = :dry
      end
    end
  end
end
