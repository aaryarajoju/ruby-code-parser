require 'json'
require 'fileutils'

class RubyCodeParser
  class ReportFormatter
    def to_markdown(violations)
      lines = ["# Static Analysis Report", ""]
      violations.each do |violation|
        candidate = violation.candidate
        lines << "## #{candidate.type.upcase}: #{candidate.constant}"
        lines << "- File: `#{candidate.file}`"
        lines << "- Score: #{candidate.score}"
        lines << "- Confidence: #{violation.confidence}"
        lines << "- Reason: #{candidate.reason}"
        lines << "- Justification: #{violation.justification}"
        lines << "- Suggested Fix: #{violation.suggested_fix}"
        lines << ""
      end
      lines.join("\n")
    end

    def to_html(violations)
      rows = violations.map do |violation|
        candidate = violation.candidate
        <<~ROW
          <section>
            <h2>#{candidate.type.upcase}: #{candidate.constant}</h2>
            <p><strong>File:</strong> #{candidate.file}</p>
            <p><strong>Score:</strong> #{candidate.score} | <strong>Confidence:</strong> #{violation.confidence}</p>
            <p><strong>Reason:</strong> #{candidate.reason}</p>
            <p><strong>Justification:</strong> #{violation.justification}</p>
            <p><strong>Suggested Fix:</strong> #{violation.suggested_fix}</p>
          </section>
        ROW
      end.join("\n")

      <<~HTML
        <!DOCTYPE html>
        <html lang="en">
          <head>
            <meta charset="utf-8" />
            <title>Static Analysis Report</title>
            <style>
              body { font-family: Arial, sans-serif; margin: 2rem; }
              section { border-bottom: 1px solid #eee; padding-bottom: 1rem; margin-bottom: 1rem; }
            </style>
          </head>
          <body>
            <h1>Static Analysis Report</h1>
            #{rows}
          </body>
        </html>
      HTML
    end

    def to_json(violations)
      JSON.pretty_generate(violations.map(&:to_h))
    end
  end

  class ReportService
    def initialize(formatter: ReportFormatter.new, output_dir: File.join('reports'), io: $stdout)
      @formatter = formatter
      @output_dir = output_dir
      @io = io
    end

    def generate(violations)
      FileUtils.mkdir_p(@output_dir)

      write_file('report.md', @formatter.to_markdown(violations))
      write_file('report.html', @formatter.to_html(violations))
      write_file('report.json', @formatter.to_json(violations))

      summarize(violations)
    end

    private

    def write_file(filename, contents)
      File.write(File.join(@output_dir, filename), contents)
    rescue Errno::EACCES => e
      @io.puts "Unable to write #{filename}: #{e.message}"
    end

    def summarize(violations)
      @io.puts "\n--- Analysis Complete ---"
      if violations.empty?
        @io.puts 'No confirmed violations.'
        return
      end

      @io.puts "Confirmed #{violations.length} violation(s). Reports saved to #{@output_dir}/report.(md|html|json)"
      violations.each do |violation|
        candidate = violation.candidate
        @io.puts "- #{candidate.type.upcase} @ #{candidate.constant} (#{candidate.file}) -> #{violation.justification}"
      end
    end
  end
end
