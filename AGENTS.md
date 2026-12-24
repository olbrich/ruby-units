# Contributor guidance

## Repository

- Library code is in `lib/ruby_units/`; built-in definitions are in
  `lib/ruby_units/unit_definitions/`, and RSpec tests are in `spec/ruby_units/`.
- Ruby 3.3 or later is required. CI tests MRI 3.3, 3.4, and 4.0, plus JRuby
  10.0.
- `require "ruby-units"` defines the top-level `Unit` alias;
  `require "ruby_units/namespaced"` does not. Preserve both entry points.

## Changes and tests

- Preserve numeric precision and account for Integer, Rational, Float,
  BigDecimal, and Complex values when changing parsing or arithmetic. Test
  absolute temperatures and differential degrees separately when relevant.
- Use `compatible?` or `kind` rather than the deprecated public `signature`
  reader. The `signature:` hash constructor option is not public.
- Configuration, definitions, and caches are shared mutable state. Tests that
  change them must restore state and not depend on execution order.
- Run focused tests with `bundle exec rspec spec/ruby_units/<file>_spec.rb`.
  The CI test command is `bundle exec rake`; YARD is checked with
  `bundle exec yard doc --fail-on-warning`.
- Follow `.rubocop.yml`, including its double-quoted string convention.
