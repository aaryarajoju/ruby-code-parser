class RubyCodeParser
  module Detectors
    # ISPDetector detects Interface Segregation Principle violations
    #
    # The Interface Segregation Principle states that clients should not
    # be forced to depend on interfaces they don't use.
    #
    # In Ruby (duck typing), this manifests as:
    # - Modules with too many methods (fat interfaces)
    # - Classes including modules but only using a few methods
    # - Large public interfaces when smaller would suffice
    class ISPDetector < BaseDetector
      def default_config
        {
          enabled: true,
          max_module_methods: 6,  # Max methods in a module
          max_public_methods: 10  # Max public methods (interface size)
        }
      end

      def detector_type
        :ISP
      end

      def analyze(class_info, file_path: nil)
        violations = []

        # Check modules for fat interfaces
        if class_info.type == :module
          method_count = class_info.method_count

          if method_count > @config[:max_module_methods]
            score = calculate_score(method_count, @config[:max_module_methods], @config[:max_module_methods] * 2)

            violations << build_candidate(
              class_info,
              file_path: file_path,
              score: score,
              reason: "Module `#{class_info.name}` has #{method_count} methods (limit: #{@config[:max_module_methods]}). Consider splitting into smaller, focused modules.",
              context: build_module_context(class_info)
            )
          end
        end

        # Check classes for large public interfaces
        public_count = class_info.public_methods.count

        if public_count > @config[:max_public_methods]
          score = calculate_score(public_count, @config[:max_public_methods], @config[:max_public_methods] * 2)

          violations << build_candidate(
            class_info,
            file_path: file_path,
            score: score,
            reason: "Class `#{class_info.name}` exposes #{public_count} public methods (limit: #{@config[:max_public_methods]}). Consider splitting the interface.",
            context: "# Public methods: #{class_info.public_methods.first(6).map(&:name).join(', ')}#{public_count > 6 ? '...' : ''}"
          )
        end

        violations
      end

      private

      def build_module_context(class_info)
        methods = (class_info.methods || []) + (class_info.class_methods || [])
        method_names = methods.first(8).map(&:name).join(', ')
        
        "module #{class_info.name}\n  # Methods: #{method_names}#{methods.count > 8 ? '...' : ''}\nend"
      end
    end
  end
end
