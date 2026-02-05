require 'syntax_tree'

class RubyCodeParser
  class ParserError < StandardError; end

  class ParserService
    def parse_paths(paths)
      files = Array(paths).map do |path|
        raise ParserError, "File not found: #{path}" unless File.exist?(path)

        code = File.read(path)
        ast = SyntaxTree.parse(code)
        ProjectFile.new(path: path, code: code, ast: ast)
      rescue SyntaxTree::Parser::ParseError => e
        raise ParserError, "Failed to parse #{path}: #{e.message}"
      end

      ProjectAST.new(files: files)
    end
  end
end
