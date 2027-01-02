#!/usr/bin/env ruby
# frozen_string_literal: true

require "json"
require "rbconfig"

before_path, after_path, extra = ARGV
abort "Usage: #{File.basename($PROGRAM_NAME)} BEFORE.json AFTER.json" if extra || before_path.nil? || after_path.nil?

if File.directory?(before_path) || File.directory?(after_path)
  abort "Both comparison paths must be directories" unless File.directory?(before_path) && File.directory?(after_path)

  before_reports = Dir.glob("*.json", base: before_path).sort
  after_reports = Dir.glob("*.json", base: after_path).sort
  abort "Benchmark report sets differ between directories" unless before_reports == after_reports
  abort "No JSON reports found in #{before_path}" if before_reports.empty?

  before_reports.each do |report|
    command = [RbConfig.ruby, __FILE__, File.join(before_path, report), File.join(after_path, report)]
    abort "Comparison failed for #{report}" unless system(*command)
  end
  exit
end

before = JSON.parse(File.read(before_path))
after = JSON.parse(File.read(after_path))
abort "Cannot compare #{before['type']} with #{after['type']}" unless before["type"] == after["type"]

before_results = before.fetch("results").to_h { |result| [result.fetch("name"), result] }
after_results = after.fetch("results").to_h { |result| [result.fetch("name"), result] }
abort "Benchmark workloads differ between reports" unless before_results.keys.sort == after_results.keys.sort
abort "Benchmark configurations differ between reports" unless before["configuration"] == after["configuration"]

metrics = case before["type"]
          when "performance"
            ["operations_per_second"]
          when "memory"
            %w[allocated_objects_per_operation retained_heap_slots_per_operation rss_delta_kib]
          else
            abort "Unknown report type: #{before['type'].inspect}"
          end

puts "#{before['type'].capitalize}: #{before_path} -> #{after_path}"
before_results.each_key do |name| # rubocop:disable Metrics/BlockLength
  metrics.each do |metric|
    previous_value = before_results[name].fetch(metric)
    current_value = after_results[name].fetch(metric)
    next unless previous_value.is_a?(Numeric) && current_value.is_a?(Numeric)

    previous = previous_value.to_f
    current = current_value.to_f
    change = (current - previous) / previous * 100 unless previous.zero?
    change = 0.0 if previous.zero? && current.zero?
    direction = if current == previous
                  "unchanged"
                elsif before["type"] == "memory"
                  current > previous ? "more memory" : "less memory"
                elsif current > previous
                  "faster"
                else
                  "slower"
                end
    label = metrics.one? ? name : "#{name}/#{metric}"
    change_label = change ? format("%+7.2f%%", change) : "new value"

    puts format("%<name>-62s %<previous>13.3f -> %<current>13.3f  %<change>9s  %<direction>s",
                name: label,
                previous: previous,
                current: current,
                change: change_label,
                direction: direction)
  end
end # rubocop:enable Metrics/BlockLength
