#!/usr/bin/env ruby
# frozen_string_literal: true

require "etc"
require_relative "support"

options = RubyUnitsBenchmark.parse_options(
  iterations: 500,
  repetitions: 5,
  warmup: 50,
  json: false
) do |opts, values|
  opts.on("-n", "--iterations COUNT", "Iterations per repetition (default: #{values[:iterations]})") do |value|
    values[:iterations] = RubyUnitsBenchmark.positive_integer(value, "--iterations")
  end
  opts.on("-r", "--repetitions COUNT", "Measured repetitions (default: #{values[:repetitions]})") do |value|
    values[:repetitions] = RubyUnitsBenchmark.positive_integer(value, "--repetitions")
  end
  opts.on("-w", "--warmup COUNT", "Warmup iterations (default: #{values[:warmup]})") do |value|
    values[:warmup] = RubyUnitsBenchmark.positive_integer(value, "--warmup")
  end
end

results = RubyUnitsBenchmark.workloads.map do |name, workload|
  options[:warmup].times { workload.call }
  elapsed = Array.new(options[:repetitions]) do
    GC.start
    started_at = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    options[:iterations].times { workload.call }
    Process.clock_gettime(Process::CLOCK_MONOTONIC) - started_at
  end
  median = RubyUnitsBenchmark.median(elapsed)

  {
    "name" => name,
    "iterations" => options[:iterations],
    "repetitions" => options[:repetitions],
    "median_seconds" => median,
    "operations_per_second" => options[:iterations] / median,
    "microseconds_per_operation" => median * 1_000_000 / options[:iterations]
  }
end

report = {
  "type" => "performance",
  "metadata" => RubyUnitsBenchmark.metadata.merge(
    "processor_count" => Etc.nprocessors
  ),
  "configuration" => {
    "iterations" => options[:iterations],
    "repetitions" => options[:repetitions],
    "warmup" => options[:warmup]
  },
  "results" => results
}

RubyUnitsBenchmark.write_report(report, options) do
  lines = ["RubyUnits performance baseline (median of #{options[:repetitions]} runs)",
           "#{report.dig('metadata', 'ruby')} on #{report.dig('metadata', 'platform')}",
           ""]
  results.each do |result|
    lines << format("%<name>-24s %<rate>12.2f ops/sec  %<duration>9.2f us/op",
                    name: result["name"],
                    rate: result["operations_per_second"],
                    duration: result["microseconds_per_operation"])
  end
  lines.join("\n")
end
