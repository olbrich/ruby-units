# frozen_string_literal: true

require "bundler/gem_tasks"
require "rbconfig"
require "rspec/core/rake_task"

RSpec::Core::RakeTask.new(:spec)

namespace :rbs do
  desc "Validate the shipped RBS signatures"
  task :validate do
    sh "bundle exec rbs -r date -I sig validate"
  end

  desc "Run RSpec with RBS runtime checks"
  task :test do
    sh "bundle", "exec", "rbs", "-r", "date", "-I", "sig", "test",
       "--target", "RubyUnits::*", "--double-suite", "rspec", "bundle", "exec", "rspec"
  end
end

desc "Start an IRB console with the local ruby-units code loaded"
task :console do
  # exec replaces the rake process, so IRB handles Ctrl-C and exit status itself
  exec "bundle", "exec", "irb", "-I", "lib", "-r", "ruby-units"
end

namespace :benchmark do # rubocop:disable Metrics/BlockLength
  desc "Run the performance baseline, optionally recording JSON to OUTPUT or [output]"
  task :performance, [:output] do |_task, args|
    output = args[:output] || ENV.fetch("OUTPUT", nil)
    command = [RbConfig.ruby, "benchmark/performance.rb"]
    command.push("--json", "--output", output) if output
    sh(*command)
  end

  desc "Run the memory baseline, optionally recording JSON to OUTPUT or [output]"
  task :memory, [:output] do |_task, args|
    output = args[:output] || ENV.fetch("OUTPUT", nil)
    command = [RbConfig.ruby, "benchmark/memory.rb"]
    command.push("--json", "--output", output) if output
    sh(*command)
  end

  desc "Compare reports supplied as [before,after] or BEFORE and AFTER"
  task :compare, %i[before after] do |_task, args|
    before = args[:before] || ENV.fetch("BEFORE", nil)
    after = args[:after] || ENV.fetch("AFTER", nil)
    abort "Provide benchmark reports as [before,after] or with BEFORE and AFTER" unless before && after

    sh RbConfig.ruby, "benchmark/compare.rb", before, after
  end

  desc "Record baselines for all supported Rubies in OUTPUT or [output]"
  task :matrix, [:output] do |_task, args|
    output = args[:output] || ENV.fetch("OUTPUT", "benchmark-results")
    command = [RbConfig.ruby, "benchmark/matrix.rb", "--output", output]
    command << "--install" if ENV.fetch("INSTALL", nil)
    command.push("--versions", ENV.fetch("RUBIES", nil)) if ENV.fetch("RUBIES", nil)
    sh(*command)
  end
end # rubocop:enable Metrics/BlockLength

task default: :spec
