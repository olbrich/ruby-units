# frozen_string_literal: true

require "json"
require "open3"
require "optparse"
require "rbconfig"
require "time"
require_relative "../lib/ruby_units/namespaced"

# Shared workloads and report helpers for the benchmark entry points.
module RubyUnitsBenchmark
  module_function

  def workloads
    distance = RubyUnits::Unit.new("12.5 km")
    temperature = RubyUnits::Unit.new("72 tempF")
    length = RubyUnits::Unit.new("3.5 m")
    addend = RubyUnits::Unit.new("2 ft")
    duration = RubyUnits::Unit.new("2.5 s")
    velocity = RubyUnits::Unit.new("9.81 m/s")
    cached_input = "12.5 kg*m/s^2"
    RubyUnits::Unit.new(cached_input)

    {
      "parse/simple" => -> { RubyUnits::Unit.new("1 m") },
      "parse/combined" => -> { RubyUnits::Unit.new("6 ft 3 in") },
      "parse/derived" => -> { RubyUnits::Unit.new("12.5 kg*m/s^2") },
      "convert/distance" => -> { distance.convert_to("ft") },
      "convert/temperature" => -> { temperature.convert_to("tempC") },
      "arithmetic/add" => -> { length + addend },
      "arithmetic/multiply" => -> { velocity * duration },
      "format/cached" => -> { velocity.to_s },
      "format/uncached" => -> { RubyUnits::Unit.new(9.81, "m/s").to_s },
      "cache/parse-hit" => -> { RubyUnits::Unit.new(cached_input) },
      "cache/parse-miss" => lambda {
        RubyUnits::Unit.clear_cache
        RubyUnits::Unit.new(cached_input)
      }
    }
  end

  def metadata
    {
      "ruby" => RUBY_DESCRIPTION,
      "ruby_engine" => RUBY_ENGINE,
      "platform" => RUBY_PLATFORM,
      "ruby_units_version" => RubyUnits::Unit::VERSION,
      "generated_at" => Time.now.utc.iso8601,
      "git_branch" => git_branch
    }
  end

  def git_branch
    branch = ENV.fetch("GITHUB_HEAD_REF", nil)
    branch = ENV.fetch("GITHUB_REF_NAME", nil) if branch.nil? || branch.empty?
    return branch unless branch.nil? || branch.empty?

    output, status = Open3.capture2e("git", "symbolic-ref", "--short", "HEAD")
    status.success? ? output.strip : nil
  rescue Errno::ENOENT
    nil
  end

  def median(values)
    sorted = values.sort
    midpoint = sorted.length / 2
    return sorted[midpoint] if sorted.length.odd?

    (sorted[midpoint - 1] + sorted[midpoint]) / 2.0
  end

  def parse_options(defaults, &configure)
    options = defaults.dup
    parser = OptionParser.new do |opts|
      opts.banner = "Usage: #{File.basename($PROGRAM_NAME)} [options]"
      configure.call(opts, options)
      opts.on("-j", "--json", "Write JSON instead of the text report") { options[:json] = true }
      opts.on("-o", "--output PATH", "Write the report to PATH") { |path| options[:output] = path }
      opts.on("-h", "--help", "Show this help") do
        puts opts
        exit
      end
    end
    parser.parse!
    abort "#{parser}\nUnexpected arguments: #{ARGV.join(' ')}" unless ARGV.empty?

    options
  end

  def write_report(report, options)
    output = options[:json] ? JSON.pretty_generate(report) : yield(report)
    if options[:output]
      File.write(options[:output], "#{output}\n")
    else
      puts output
    end
  end

  def positive_integer(value, option)
    Integer(value, 10).tap { |number| raise ArgumentError if number <= 0 }
  rescue ArgumentError
    abort "#{option} must be a positive integer"
  end
end
