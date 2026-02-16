# frozen_string_literal: true

require_relative 'base_validation_strategy'

class RubyCodeParser
  module Strategies
    module Validation
      # Validation strategy for Interface Segregation Principle (ISP)
      class ISPValidationStrategy < BaseValidationStrategy
        @principle_type = :isp
      end
    end
  end
end
