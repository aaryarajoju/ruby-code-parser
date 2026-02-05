require 'digest'

class RubyCodeParser
  ProjectFile = Struct.new(:path, :code, :ast, keyword_init: true)

  class ProjectAST
    attr_reader :files

    def initialize(files:)
      @files = files
    end

    def each_file
      files.each { |file| yield file }
    end

    def source_for(path)
      files.find { |file| file.path == path }&.code
    end
  end

  class MethodInfo
    attr_reader :name, :class_method, :visibility, :line, :arity,
                :signature, :body_source, :call_chain_lengths,
                :instantiations, :instance_variables, :structural_hash,
                :inferred_type

    def initialize(name:, class_method:, visibility:, line:, signature:, body_source:, call_chain_lengths:, instantiations:, instance_variables:, inferred_type:)
      @name = name
      @class_method = class_method
      @visibility = visibility
      @line = line
      @signature = signature
      @arity = extract_arity(signature)
      @body_source = body_source
      @call_chain_lengths = call_chain_lengths
      @instantiations = instantiations
      @instance_variables = instance_variables
      @inferred_type = inferred_type
      @structural_hash = Digest::SHA1.hexdigest(body_source.gsub(/\s+/, ' ').strip)
    end

    private

    def extract_arity(signature)
      return 0 if signature.nil? || signature.strip.empty?

      args = signature
               .gsub(/def\s+[^\(]+\(/, '')
               .gsub(/def\s+[^\s]+\s+/, '')
               .gsub(/\)\s*$/, '')
               .strip
      return 0 if args.empty?

      args.split(',').map(&:strip).reject(&:empty?).length
    end
  end

  class ClassInfo
    attr_reader :name, :file_path, :type, :superclass, :range,
                :method_infos, :call_chain_lengths, :instantiations,
                :included_modules, :extended_modules
    attr_accessor :attr_reader_count, :attr_writer_count, :attr_accessor_count

    def initialize(name:, file_path:, type:, superclass:, range:, source:)
      @name = name
      @file_path = file_path
      @type = type
      @superclass = superclass
      @range = range
      @source = source
      @method_infos = []
      @call_chain_lengths = []
      @instantiations = Hash.new(0)
      @included_modules = []
      @extended_modules = []
      @attr_reader_count = 0
      @attr_writer_count = 0
      @attr_accessor_count = 0
    end

    def source
      @source.dup
    end

    def register_method(method_info)
      @method_infos << method_info
      @call_chain_lengths.concat(method_info.call_chain_lengths)
      method_info.instantiations.each { |const| @instantiations[const] += 1 }
    end

    def record_includes(include_targets)
      @included_modules.concat(include_targets)
    end

    def record_extends(extend_targets)
      @extended_modules.concat(extend_targets)
    end

    def instance_method_count
      @method_infos.count { |method| !method.class_method }
    end

    def class_method_count
      @method_infos.count(&:class_method)
    end

    def public_method_count
      @method_infos.count { |method| method.visibility == :public }
    end

    def total_methods
      instance_method_count + class_method_count
    end
  end

  class SemanticModel
    attr_reader :project_ast, :class_index

    def initialize(project_ast:, class_index:)
      @project_ast = project_ast
      @class_index = class_index
    end

    def classes
      class_index
    end

    def fetch_class(name)
      class_index[name]
    end

    def each_class(&block)
      class_index.values.each(&block)
    end
  end

  class ViolationCandidate
    attr_reader :type, :file, :constant, :score, :reason, :location, :context

    def initialize(type:, file:, constant:, score:, reason:, location:, context:)
      @type = type
      @file = file
      @constant = constant
      @score = score
      @reason = reason
      @location = location
      @context = context
    end

    def to_h
      {
        type: type.to_s.upcase,
        file: file,
        class: constant,
        score: score.round(2),
        reason: reason,
        location: location,
        context: context
      }
    end
  end

  class ValidatedViolation
    attr_reader :candidate, :confidence, :justification, :suggested_fix

    def initialize(candidate:, confidence:, justification:, suggested_fix:)
      @candidate = candidate
      @confidence = confidence
      @justification = justification
      @suggested_fix = suggested_fix
    end

    def to_h
      candidate.to_h.merge(
        confidence: confidence.round(2),
        justification: justification,
        suggestion: suggested_fix
      )
    end
  end
end
