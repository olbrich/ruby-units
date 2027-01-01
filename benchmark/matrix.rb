#!/usr/bin/env ruby
# frozen_string_literal: true

require "fileutils"
require "optparse"

SUPPORTED_RUBIES = %w[3.3 3.4 4.0 4.1 jruby-10.0].freeze

options = {
  output: "benchmark-results",
  install: false,
  versions: SUPPORTED_RUBIES
}

parser = OptionParser.new do |opts|
  opts.banner = "Usage: #{File.basename($PROGRAM_NAME)} [options]"
  opts.on("-o", "--output DIRECTORY", "Output directory (default: #{options[:output]})") do |value|
    options[:output] = value
  end
  opts.on("--versions LIST", "Comma-separated Ruby versions (default: #{SUPPORTED_RUBIES.join(',')})") do |value|
    options[:versions] = value.split(",").map(&:strip).reject(&:empty?)
  end
  opts.on("--install", "Install missing Ruby versions with mise") { options[:install] = true }
  opts.on("-h", "--help", "Show this help") do
    puts opts
    exit
  end
end
parser.parse!
abort "#{parser}\nUnexpected arguments: #{ARGV.join(' ')}" unless ARGV.empty?
abort "No Ruby versions were provided" if options[:versions].empty?
abort "mise is required; install it from https://mise.jdx.dev/" unless system("mise", "--version", out: File::NULL)

FileUtils.mkdir_p(options[:output])
benchmark_environment = ENV.to_h.reject do |key, _value|
  key.start_with?("BUNDLE_", "BUNDLER_", "GEM_", "__MISE_", "MISE_") ||
    %w[RUBYLIB RUBYOPT].include?(key)
end
run = lambda do |*command, **system_options|
  system(benchmark_environment, *command, **system_options, unsetenv_others: true)
end

options[:versions].each do |version|
  tool = "ruby@#{version}"
  unless run.call("mise", "exec", tool, "--", "ruby", "-v", out: File::NULL, err: File::NULL)
    abort "#{tool} is unavailable; rerun with --install" unless options[:install]

    abort "Failed to install #{tool}" unless run.call("mise", "install", tool)
  end

  label = version.tr(".", "-")
  {
    "performance" => "performance.rb",
    "memory" => "memory.rb"
  }.each do |type, script|
    output = File.join(options[:output], "#{type}-#{label}.json")
    command = [
      "mise", "exec", tool, "--",
      "ruby", File.join("benchmark", script), "--json", "--output", output
    ]
    puts "Recording #{type} baseline for #{version}"
    abort "Failed to record #{type} baseline for #{version}" unless run.call(*command)
  end
end

puts "Baselines written to #{options[:output]}"
