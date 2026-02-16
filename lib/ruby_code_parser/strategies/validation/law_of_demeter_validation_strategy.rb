# frozen_string_literal: true

require_relative 'base_validation_strategy'

class RubyCodeParser
  module Strategies
    module Validation
      # Validation strategy for Law of Demeter
      class LawOfDemeterValidationStrategy < BaseValidationStrategy
        @principle_type = :law_of_demeter
      end
    end
  end
end
