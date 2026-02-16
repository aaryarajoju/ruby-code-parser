#!/usr/bin/env ruby
# frozen_string_literal: true

# Test script for Ruby Code Parser

require 'bundler/setup'
require_relative 'lib/ruby_code_parser'

puts "=" * 60
puts "Testing Ruby Code Parser"
puts "=" * 60

# Test 1: Semantic Model Builder
puts "\n1. Testing SemanticModelBuilder..."
source = File.read('test_code/sample.rb')
builder = RubyCodeParser::SemanticModelBuilder.new
classes = builder.build(source, file_path: 'test_code/sample.rb')

puts "   Found #{classes.count} classes:"
classes.each do |c|
  puts "   - #{c.name}:"
  puts "     Type: #{c.type}"
  puts "     Methods: #{c.method_count} (#{c.class_method_count} class, #{c.instance_method_count} instance)"
  puts "     Instance vars: #{c.instance_variables&.count || 0}"
  if c.methods && c.methods.any?
    puts "     First few methods: #{c.methods.first(3).map(&:name).join(', ')}"
  end
  if c.class_methods && c.class_methods.any?
    puts "     Class methods: #{c.class_methods.first(3).map(&:name).join(', ')}"
  end
end

# Test 2: Detector Pipeline
puts "\n2. Testing DetectorPipeline..."
detectors = [
  RubyCodeParser::Detectors::SRPDetector.new,
  RubyCodeParser::Detectors::LawOfDemeterDetector.new,
  RubyCodeParser::Detectors::InformationExpertDetector.new,
  RubyCodeParser::Detectors::OveruseClassMethodsDetector.new
]

pipeline = RubyCodeParser::DetectorPipeline.new(detectors: detectors, config: { verbose: true })
candidates = pipeline.run(classes, file_path: 'test_code/sample.rb')

puts "   Found #{candidates.count} violation candidates:"
candidates.each do |c|
  puts "   - [#{c.type}] #{c.class_name}: #{c.reason[0..80]}..."
end

# Test 3: Full Analysis via Facade
puts "\n3. Testing Full Analysis Pipeline..."
violations = RubyCodeParser.analyze('test_code/sample.rb')

puts "   Found #{violations.count} validated violations"

# Test 4: Generate report
puts "\n4. Generating Report..."
reporter = RubyCodeParser::Reporter.new
reporter.generate(violations)

puts "\n" + "=" * 60
puts "Test Complete!"
puts "=" * 60
