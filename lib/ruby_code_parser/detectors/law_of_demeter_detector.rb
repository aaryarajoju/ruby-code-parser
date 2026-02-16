class RubyCodeParser
  module Detectors
    # LawOfDemeterDetector detects Law of Demeter violations
    #
    # The Law of Demeter states that a method should only call:
    # - Methods on self
    # - Methods on parameters passed to it
    # - Methods on objects it creates
    # - Methods on its direct component objects
    #
    # Violations are "train wrecks" like: user.account.settings.theme
    class LawOfDemeterDetector < BaseDetector
      def default_config
        {
          enabled: true,
          max_chain: 3,  # Maximum allowed method chain length
          ignore_common_chains: true  # Ignore common Ruby patterns
        }
      end

      def detector_type
        :LAW_OF_DEMETER
      end

      def analyze(class_info, file_path: nil)
        violations = []

        all_methods = (class_info.methods || []) + (class_info.class_methods || [])

        all_methods.each do |method_info|
          method_violations = check_method(class_info, method_info, file_path)
          violations.concat(method_violations)
        end

        violations
      end

      private

      def check_method(class_info, method_info, file_path)
        violations = []
        call_chains = method_info.call_chains || []

        call_chains.each do |chain|
          next if chain.length <= @config[:max_chain]
          next if should_ignore_chain?(chain)

          score = calculate_score(chain.length, @config[:max_chain], @config[:max_chain] + 4)

          violations << build_candidate(
            class_info,
            method_info: method_info,
            file_path: file_path,
            score: score,
            reason: "Method `#{method_info.name}` contains a call chain of length #{chain.length}: `#{format_chain(chain)}`",
            context: extract_chain_context(method_info, chain)
          )
        end

        violations
      end

      def should_ignore_chain?(chain)
        return false unless @config[:ignore_common_chains]

        chain_str = chain.chain.join('.')
        
        # Common acceptable patterns
        ignored_patterns = [
          /^Rails\./,
          /^ActiveRecord\./,
          /^params\[/,
          /\.to_s\.to_i/,
          /\.map\.\w+/,
          /\.select\.\w+/,
          /\.where\.\w+/,
          /\.order\.\w+/,
          /\.joins\.\w+/,
          /\.includes\.\w+/,
          /^response\./,
          /^request\./
        ]

        ignored_patterns.any? { |pattern| chain_str.match?(pattern) }
      end

      def format_chain(chain)
        chain_parts = chain.chain || []
        if chain_parts.length > 6
          chain_parts.first(3).join('.') + '...' + chain_parts.last(2).join('.')
        else
          chain_parts.join('.')
        end
      end

      def extract_chain_context(method_info, chain)
        if method_info.body_source
          # Try to find the line with the chain
          lines = method_info.body_source.lines
          chain_source = chain.source || chain.chain.join('.')
          
          relevant_lines = lines.select { |l| l.include?(chain_source.split('.').first(2).join('.')) }
          
          if relevant_lines.any?
            relevant_lines.first(3).join
          else
            lines.first(6).join
          end
        else
          "# Call chain: #{chain.chain.join('.')}"
        end
      end
    end
  end
end
