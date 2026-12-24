# frozen_string_literal: true

require "bundler/gem_tasks"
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

task default: :spec
