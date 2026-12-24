# frozen_string_literal: true

source "https://rubygems.org"

# These gems are not needed at runtime or for the normal test suite.
group :optional do
  gem "debug", ">= 1.0.0", platform: :mri
  gem "gem-ctags"
  gem "guard-rspec"
  gem "irb"
  gem "pry"
  group :rbs_check, optional: true do
    gem "rbs", ">= 4.3"
  end
  gem "redcarpet", platform: :mri # redcarpet doesn't support jruby
  gem "reek"
  gem "ruby-lsp"
  gem "ruby-maven", platform: :jruby
  gem "ruby-prof", platform: :mri
  gem "simplecov-html"
  gem "solargraph"
  gem "steep"
  gem "terminal-notifier"
  gem "terminal-notifier-guard"
  gem "webrick"
  eval_gemfile("Gemfile.qlty")
end

gem "bigdecimal"
gem "rake"
gem "rspec", "~> 3.0"
gem "simplecov"
gem "yard"

gemspec
