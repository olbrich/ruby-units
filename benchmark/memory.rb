#!/usr/bin/env ruby
# frozen_string_literal: true

require_relative "support"

options = RubyUnitsBenchmark.parse_options(
  iterations: 250,
  warmup: 10,
  json: false
) do |opts, values|
  opts.on("-n", "--iterations COUNT", "Objects retained per workload (default: #{values[:iterations]})") do |value|
    values[:iterations] = RubyUnitsBenchmark.positive_integer(value, "--iterations")
  end
  opts.on("-w", "--warmup COUNT", "Warmup iterations (default: #{values[:warmup]})") do |value|
    values[:warmup] = RubyUnitsBenchmark.positive_integer(value, "--warmup")
  end
end

def resident_size_kib
  output = IO.popen(["ps", "-o", "rss=", "-p", Process.pid.to_s], &:read)
  Integer(output, 10)
end

def gc_stat_value(stat)
  GC.stat.fetch(stat, nil)
rescue NotImplementedError
  nil
end

results = RubyUnitsBenchmark.workloads.map do |name, workload| # rubocop:disable Metrics/BlockLength
  options[:warmup].times { workload.call }
  GC.start

  allocated_before = gc_stat_value(:total_allocated_objects)
  heap_before = gc_stat_value(:heap_live_slots)
  rss_before = resident_size_kib
  GC.disable
  retained = Array.new(options[:iterations]) { workload.call }
  allocated_after = gc_stat_value(:total_allocated_objects)
  GC.enable
  GC.start
  heap_after = gc_stat_value(:heap_live_slots)
  rss_after = resident_size_kib
  allocated_objects = allocated_after - allocated_before if allocated_before && allocated_after
  retained_heap_slots = heap_after - heap_before if heap_before && heap_after

  result = {
    "name" => name,
    "iterations" => options[:iterations],
    "allocated_objects" => allocated_objects,
    "allocated_objects_per_operation" => allocated_objects&.fdiv(options[:iterations]),
    "retained_heap_slots" => retained_heap_slots,
    "retained_heap_slots_per_operation" => retained_heap_slots&.fdiv(options[:iterations]),
    "rss_before_kib" => rss_before,
    "rss_after_kib" => rss_after,
    "rss_delta_kib" => rss_after - rss_before
  }
  retained.clear
  GC.start
  result
end # rubocop:enable Metrics/BlockLength

report = {
  "type" => "memory",
  "metadata" => RubyUnitsBenchmark.metadata,
  "configuration" => {
    "iterations" => options[:iterations],
    "warmup" => options[:warmup]
  },
  "results" => results
}

RubyUnitsBenchmark.write_report(report, options) do
  lines = ["RubyUnits memory baseline (#{options[:iterations]} retained results)",
           "#{report.dig('metadata', 'ruby')} on #{report.dig('metadata', 'platform')}",
           ""]
  results.each do |result|
    allocated = result["allocated_objects_per_operation"]
    retained = result["retained_heap_slots_per_operation"]
    lines << format(
      "%<name>-24s %<allocated>7s allocated/op  %<retained>7s live slots/op  %<rss>8d KiB RSS delta",
      name: result["name"],
      allocated: allocated ? format("%.1f", allocated) : "n/a",
      retained: retained ? format("%.1f", retained) : "n/a",
      rss: result["rss_delta_kib"]
    )
  end
  lines.join("\n")
end
