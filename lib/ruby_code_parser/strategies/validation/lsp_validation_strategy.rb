# frozen_string_literal: true

require_relative 'base_validation_strategy'

class RubyCodeParser
  module Strategies
    module Validation
      # Validation strategy for Liskov Substitution Principle (LSP)
      class LSPValidationStrategy < BaseValidationStrategy
        @principle_type = :lsp
      end
    end
  end
end
