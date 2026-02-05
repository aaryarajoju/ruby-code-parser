require 'digest'

class RubyCodeParser
  module Support
    module TextMetrics
      module_function

      def call_chain_lengths(source)
        return [] unless source

        source.lines.flat_map do |line|
          line.scan(/(?:[a-z_]\w*\.){2,}[a-z_]\w*/i).map { |match| match.count('.') + 1 }
        end
      end

      def instantiations(source)
        return [] unless source

        source.scan(/\b([A-Z]\w*(?:::\w+)*)\.new\b/).flatten
      end

      def attr_macro_counts(source)
        {
          attr_reader: source.scan(/\battr_reader\b/).length,
          attr_writer: source.scan(/\battr_writer\b/).length,
          attr_accessor: source.scan(/\battr_accessor\b/).length
        }
      end

      def included_modules(source)
        source.scan(/\binclude\s+([A-Z]\w*(?:::\w+)*)/).flatten
      end

      def extended_modules(source)
        source.scan(/\bextend\s+([A-Z]\w*(?:::\w+)*)/).flatten
      end

      def method_signature(body_source)
        body_source.lines.first.to_s.strip
      end

      def instance_variables(body_source)
        body_source.scan(/@[\w]+/).map(&:strip).uniq
      end

      def conditional_dispatch_count(source)
        source.scan(/\.(?:is_a\?|instance_of\?)/).length +
          source.scan(/case\s+[A-Z]/).length
      end

      def chain_excerpt(method_info, max_lines: 6)
        snippet = method_info.body_source.lines.first(max_lines).join.strip
        snippet.empty? ? method_info.body_source.strip : snippet
      end

      def normalized_body_hash(body_source)
        Digest::SHA1.hexdigest(body_source.gsub(/\s+/, ' ').strip)
      end

      def information_distribution(source)
        {
          ivar: source.scan(/@[\w]+/).length,
          external: source.scan(/\b[a-z_]\w*\.[a-z_]\w*/).length
        }
      end
    end
  end
end
