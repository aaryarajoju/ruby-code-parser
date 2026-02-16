# frozen_string_literal: true

require_relative 'base_validation_strategy'

class RubyCodeParser
  module Strategies
    module Validation
      # Validation strategy for Overuse of Class Methods
      class OveruseClassMethodsValidationStrategy < BaseValidationStrategy
        @principle_type = :overuse_class_methods
      end
    end
  end
end
