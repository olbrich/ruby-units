# frozen_string_literal: true

require "bundler/gem_tasks"
require "rspec/core/rake_task"

RSpec::Core::RakeTask.new(:spec)

desc "Start an IRB console with the local ruby-units code loaded"
task :console do
  # exec replaces the rake process, so IRB handles Ctrl-C and exit status itself
  exec "bundle", "exec", "irb", "-I", "lib", "-r", "ruby-units"
end

task default: :spec
