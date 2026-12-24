# Ruby Units

Kevin C. Olbrich, Ph.D.

Project page:
[http://github.com/olbrich/ruby-units](http://github.com/olbrich/ruby-units)

## Introduction

Many technical applications make use of specialized calculations at some point.
Frequently, these calculations require unit conversions to ensure accurate
results. Needless to say, this is a pain to properly keep track of, and is prone
to numerous errors.

## Solution

The 'Ruby units' gem is designed to simplify the handling of units for
scientific calculations. The units of each quantity are specified when a Unit
object is created and the Unit class will handle all subsequent conversions and
manipulations to ensure an accurate result.

## Installation

This package requires Ruby 3.3 or later.

This package may be installed using:

```bash
gem install ruby-units
```

or add this to your `Gemfile`

```ruby
gem 'ruby-units'
```

## RBS signatures

The gem ships an initial RBS signature set for `RubyUnits::Unit`,
`Unit::Definition`, the `Numeric`/`String`/`Array` conversion helpers, and
selected `Date` and `Time` extensions. RBS is an optional development
dependency, not a runtime dependency of the gem. To validate the signatures in
this repository, install the optional dependencies and run:

```sh
bundle exec rake rbs:validate
```

To run the RSpec suite with RBS runtime checks on `RubyUnits` classes, run
`bundle exec rake rbs:test`. This is separate from the normal test task and may
report mismatches while the initial signatures are being refined. Tests that
deliberately pass invalid types may also fail because the runtime checker can
replace the method's own error. CI validates signatures on each supported Ruby
version but does not run the runtime-checked suite.

For type information on hover in VS Code, install the Steep extension
(`soutaro.steep-vscode`) and the optional development dependencies with
`bundle install`. The included `Steepfile` checks the Ruby files under `lib`
using these signatures. Hover over recognized method calls to see their types.
RSpec specs are not currently included in this Steep target. The initial
signatures do not yet cover all implementation details, so Steep will report
diagnostics in the gem itself.

These signatures cover the common public API rather than every dynamically
accepted input or internal helper. The variadic `Unit` constructor and
coercion-heavy operations are intentionally broad. The standard `Time#+` and
`Time#-` signatures also do not express the `DateTime` fallback for out-of-range
results.

## Usage

```ruby
unit = Unit.new("1")                 # constant only
unit = Unit.new("mm")                # unit only (defaults to a scalar of 1)
unit = Unit.new("1 mm")              # create a simple unit
unit = Unit.new("1 mm/s")            # a compound unit
unit = Unit.new("1 mm s^-1")         # in exponent notation
unit = Unit.new("1 kg*m^2/s^2")      # complex unit
unit = Unit.new("1 kg m^2 s^-2")     # complex unit
unit = Unit.new("1 mm")              # shorthand
unit = "1 mm".to_unit                # convert string object
unit = 5.to_unit                     # convert a Numeric to a unitless Unit
unit = Unit.new("$1.50")             # currency, with units of USD
unit = Unit.new('1/4 cup')           # Rational number
unit = Unit.new('1+1i mm')           # Complex Number
# keyword arguments
unit = Unit.new(scalar: 1.5, numerator: ["<meter>"], denominator: ["<second>"])
```

The dollar sign (`$`, for USD) is currently the only unit symbol supported
before a number.

### Rules

1. A quantity normally has one scalar; common combined measurements and
   durations are also supported.
2. use SI notation when possible
3. spaces in units are allowed, but ones like '11/m' will be recognized as '11
   1/m'.

### Compound unit formats

Use `/` for rates and `*`, spaces, or exponents to combine units:

```ruby
Unit.new("10 m/s")
Unit.new("2 kg*m/s^2")
Unit.new("1 m s^-1")
Unit.new("5 mg/100 ml").scalar  #=> (1/20), with units "mg/ml"
```

Combined measurements can also use feet and inches, pounds and ounces, or stone
and pounds. Clock-style durations use hours and minutes, with optional seconds:

```ruby
Unit.new("5 ft 6 in")
Unit.new("-5' 3/4\"")
Unit.new("6 lbs, 5 oz")
Unit.new("6 lbs, 5 3/4 oz")
Unit.new("14 stone, 4 pounds")
Unit.new("1:23:45.67")
```

The resulting `Unit` exposes its scalar and units:

```ruby
unit = Unit.new("-5' 3/4\"")
unit.scalar  #=> (-81/16)
unit.units   #=> "ft"
```

### Mixed fractions

Write a mixed fraction with a space or hyphen between the whole and fractional
parts. A leading minus sign applies to the entire value. Fractional values
remain exact `Rational` numbers, unless the result is an integer:

```ruby
Unit.new("1 1/2 m").scalar   #=> (3/2)
Unit.new("1-1/2 m").scalar   #=> (3/2)
Unit.new("-1 1/2 m").scalar  #=> (-3/2)
```

The whole part must be an integer. Write the numerator and denominator without
spaces around `/`; a zero denominator raises `ZeroDivisionError`.

### Guidance for coding assistants

When generating code that uses ruby-units:

- Require `ruby-units`, or use `ruby_units/namespaced` to avoid the global
  `Unit` alias. `RubyUnits::Unit` works with either entry point.
- Construct quantities with their units, for example
  `RubyUnits::Unit.new("5 m")`. A numeric value's `to_unit` is unitless; passing
  a unit to it requests a conversion, not the attachment of units.
- Use `convert_to` for conversions and `compatible?` to check dimensions; don't
  use the deprecated `signature` reader or persist its value.
- Distinguish absolute temperatures such as `tempC` from temperature differences
  such as `degC`.
- Preserve the required numeric precision. Rational strings such as `"1/2 m"`
  retain exact fractions; enabling BigDecimal parsing requires
  `require "bigdecimal"` first.
- Test conversions, incompatible units, and any relevant temperature or
  precision boundaries. Avoid redefining shared units while dependent quantities
  are in use.

### Unit compatibility

Many methods require that the units of two operands are compatible. Compatible
units are those that can be easily converted into each other, such as 'meters'
and 'feet'.

```ruby
unit1 =~ unit2                  #=> true if units are compatible
unit1.compatible?(unit2)        #=> true if units are compatible
```

Dimensional exponents must be between -19 and 19, inclusive, including after
multiplication or division. `Unit#signature` identifies the tracked dimensions;
counting, solid-angle, and logarithmic units currently do not contribute to it.
Direct access to `Unit#signature` is deprecated; use `compatible?` to compare
dimensions or `kind` for a named classification instead. Signature values and
the keys of `Unit.kinds` have changed to eliminate collisions and should not be
persisted. The `signature:` hash constructor option is internal and is no longer
accepted.

### Hash and Set keys

When Units are used as Hash keys or Set members, `eql?` compares their
dimensions, absolute-versus-differential temperature kind, stored scalar type,
and base value. Equivalent quantities with the same scalar type share a key:

```ruby
lengths = { Unit.new("1 m") => "length" }
lengths[Unit.new("100 cm")]                    #=> "length"
lengths[Unit.new(scalar: 1.0, numerator: ["<meter>"])] #=> nil (Float)
Unit.new("0 m").eql?(Unit.new("0 s"))          #=> false
Unit.new("1 tempK").eql?(Unit.new("1 degK"))   #=> false
```

Complex scalars also retain the numeric types of their real and imaginary
components. Base values are compared exactly, without rounding. Floating-point
conversion can therefore cause mathematically equivalent values to have
distinct keys. Distinct Units containing NaN also remain distinct keys.
This key comparison is stricter than `==`, which retains its existing coercion
and zero-comparison behavior. Units and plain numbers are distinct keys.

Units are not yet fully immutable: avoid changing a Unit or its exposed
internal values after using it as a Hash key or Set member.

### Value objects and immutability

The goal is for Units to be immutable value objects. The current status of each
part of the contract is:

- **Implemented: key comparison.** The Hash and Set key semantics described
  above are in place, and ordinary `==` retains its existing behavior. Key
  stability is not yet guaranteed, because Units can still be mutated.
- **Implemented: equivalent representations.** Equivalent quantities can use
  different display units: converting `1 m` to centimeters gives `100 cm`
  without changing the original. Neither a distinct object nor reuse is
  guaranteed; reuse must preserve the observable representation. Currently,
  `dup` and `clone` return the original Unit, so they do not isolate it from
  mutation. Once Units are immutable, they and no-op operations may safely
  return the original.
- **Not yet guaranteed: stable values.** A published Unit's quantity,
  dimensions, equality, and hash must not change through public operations,
  returned values, constructor inputs, or registry changes. Arithmetic and
  conversion must not modify their operands. Public `Unit#copy` and exposed
  mutable data currently permit changes.
- **Partially implemented: input ownership.** Construction copies unit-token
  arrays and deduplicates their strings, which may reuse already frozen strings.
  Ordinary String tokens are frozen without freezing caller-owned strings, but a
  String subclass overriding `dedup` can bypass that protection. Numeric scalars
  that cannot be safely owned will be rejected without silently freezing
  caller-owned values or losing precision; currently, custom scalars can still
  be frozen or shared. Public `copy` can also replace a Unit's state.
- **Not yet guaranteed: formatting safety.** Formatting must honor its
  arguments and configuration without exposing mutable caches. Configuration
  may change presentation, but not a Unit's quantity or hash. Cached output
  can currently be changed by callers and can ignore formatting arguments.
- **Not yet implemented: definition lifecycle.** Definition changes are to be
  limited to a setup phase that resolves dependent definitions before
  publication. Later additions must not change existing definitions or parsing
  meanings. Runtime redefinition is currently allowed and does not recompute
  dependent definitions.

The mutability of returned formatted strings and the migration details for
registry changes are still undecided. See [Deprecations](#deprecations) for
the planned transition away from `Unit#copy`.

### Unit Math

```text
Unit#+()      # Add. usually requires compatible units; zero is a special case
Unit#-()      # Subtract. usually requires compatible units; zero is a special case
Unit#*()      # Multiply.
Unit#/()      # Divide.
Unit#**()     # Exponentiate using an integer, rational, or supported root exponent
Unit#inverse  # Returns 1/unit
Unit#abs      # Returns the absolute value; unitless results are plain numbers
Unit#ceil     # rounds quantity to next highest integer
Unit#floor    # rounds quantity down to next lower integer
Unit#round    # rounds quantity to nearest integer
Unit#truncate # truncates quantity to an integer
Unit#to_int   # returns the quantity as an integer if unitless
Unit#divmod   # divide and return quotient and remainder
Unit#remainder# returns remainder of division
Unit#quo      # divides, without necessarily converting the quotient to a float
```

Unit will coerce other objects into a Unit if used in a formula. This means...

```ruby
Unit.new("1 mm") + "2 mm"  == Unit.new("3 mm")
```

This will work as expected so long as you start the formula with a `Unit`
object.

### Conversions & Comparisons

Units can be converted to other units in a couple of ways.

```ruby
unit.convert_to('ft')             # convert
unit1 = unit >> "ft"              # convert to 'feet'
unit >>= "ft"                     # convert and reassign the variable
unit3 = unit1 + unit2             # resulting object will have the units of unit1
unit3 = unit1 - unit2             # resulting object will have the units of unit1
unit1 <=> unit2                   # compares compatible base quantities
unit1 === unit2                   # true if scalar and displayed units match
unit1 + unit2 >> "ft"             # converts result of math to 'ft'
(unit1 + unit2).convert_to('ft')  # converts result to 'ft'
```

Any object that defines a `to_unit` method will be automatically coerced to a
unit during calculations.

### Text Output

Units will display themselves nicely based on the display_name for the units and
prefixes. Since `Unit` implements a `Unit#to_s`, all that is needed in most
cases is:

```ruby
"#{Unit.new('1 mm')}"  #=> "1 mm"
```

The `to_s` also accepts some options.

```ruby
Unit.new('1.5 mm').to_s("%0.2f")  # "1.50 mm".  Enter any valid format
                                  #   string.  Also accepts strftime format
Unit.new('10 mm').to_s("%0.2f in")# "0.39 in". can also format and convert in
                                  # the same time.
Unit.new('1.5 mm').to_s("in")     # converts to inches before printing
Unit.new("2 m").to_s(:ft)         # returns 6'7"
Unit.new("100 kg").to_s(:lbs)     # returns 220 lbs, 7 oz
Unit.new("100 kg").to_s(:stone)   # returns 15 stone, 10 lb
```

You can also use Ruby's standard string formatting operator (`%`) with units:

```ruby
'%0.2f' % '1 mm'.to_unit          # "1.00 mm"
'%0.2f in' % '1 mm'.to_unit       # "0.04 in" - format and convert
'%.2e' % '1000 m'.to_unit         # "1.00e+03 m" - scientific notation
```

Strings can be converted to units using the `convert_to` method:

```ruby
'10 mm'.convert_to('cm')          # converts directly to centimeters
'100 km/h'.convert_to('m/s')      # converts compound units
```

### Time Helpers

Ruby-units extends the `Time`, `Date`, and `DateTime` classes to support
unit-based arithmetic, allowing you to add or subtract durations naturally.

#### Adding and Subtracting Durations

```ruby
Time.now + Unit.new("10 min")   #=> 10 minutes from now
Time.now - Unit.new("2 hours")  #=> 2 hours ago

Date.today + Unit.new("1 week")  #=> 7 days from today
Date.today - Unit.new("30 days") #=> 30 days ago
```

**Important:** When adding or subtracting years, decades, or centuries, the
duration is converted to days and rounded. These are fixed-duration
approximations, not calendar-aware arithmetic: adding one year to January 1,
2024 yields December 31, 2024.

```ruby
Time.now + Unit.new("1 year")    #=> Approximately 365 days from now
Time.now - Unit.new("1 decade")  #=> Approximately 3650 days ago
```

For more precise durations, use smaller units (hours, minutes, seconds):

```ruby
Time.now + Unit.new("24 hours")  #=> Exactly 24 hours from now
```

#### Converting Time and Date to Units

You can convert `Time` objects to units representing the duration since the Unix
epoch:

```ruby
Time.now.to_unit              #=> Duration in seconds since epoch
Time.now.to_unit('hours')     #=> Duration in hours since epoch
Time.now.to_unit('days')      #=> Duration in days since epoch
```

You can convert `Date` objects to units representing the astronomical Julian day
(`Date#ajd`), expressed in days:

```ruby
Date.today.to_unit            #=> Astronomical Julian day, expressed in days
Date.today.to_unit('week')    #=> The same value expressed in weeks
Date.today.to_unit('year')    #=> The same value expressed in years
```

#### Creating Time from Units

Use `Time.at` to create a Time object from a duration unit:

```ruby
Time.at(Unit.new("1000 seconds"))           #=> Time 1000 seconds after epoch
Time.at(Unit.new("1 hour"), 500, :ms)       #=> 1 hour + 500 ms after epoch
```

#### Convenience Methods

The `Time.in` method provides a shorthand for calculating future times:

```ruby
Time.in('5 min')    #=> 5 minutes from now
Time.in('2 hours')  #=> 2 hours from now
```

#### Duration Formats

Durations may be entered as `HH:MM:SS.fraction`. Their displayed units can vary:

```ruby
Unit.new('1:00')     #=> 1 h
Unit.new('0:30')     #=> 30 min
Unit.new('0:30:30')  #=> 61/2 min (30 minutes and 30 seconds)
```

If only one ":" is present, it is interpreted as the separator between hours and
minutes.

#### Compatibility with Chronic

Several helpers are available for working with natural language time parsing.
Note: If you include the 'Chronic' gem, you can specify times in natural
language.

```ruby
Unit.new('min').since(DateTime.parse('9/18/06 3:00pm'))
```

#### Range Errors and DateTime Fallback

If time arithmetic would result in a date outside the valid range for the `Time`
class (typically 1970-2038 on 32-bit systems), ruby-units automatically falls
back to using `DateTime` objects to handle the calculation.

### Ranges

```ruby
(Unit.new('0 h')..Unit.new('10 h')).each {|x| p x}
```

works so long as the starting point has an integer scalar

### Math Functions

Ruby-units extends selected `Math` functions to work with Unit objects.

#### Supported Functions

**Trigonometric Functions** (angles converted to radians automatically):

- `sin`, `cos`, `tan` - Standard trigonometric functions
- `sinh`, `cosh`, `tanh` - Hyperbolic trigonometric functions

**Inverse Trigonometric Functions** (return angles in radians as Unit objects
for dimensionless Unit inputs, or for two compatible Unit inputs to `atan2`;
ordinary numeric inputs return numbers):

- `asin`, `acos`, `atan` - Inverse trigonometric functions
- `atan2` - Two-argument arctangent for full quadrant determination

**Root Functions** (preserve dimensional analysis):

- `sqrt` - Square root (e.g., √(4 m²) = 2 m)
- `cbrt` - Cube root (e.g., ³√(27 m³) = 3 m)

**Other Functions**:

- `hypot` - Euclidean distance calculation with units
- `log`, `log10` - Logarithmic functions (extract scalar from units)

#### Examples

```ruby
# Trigonometric functions with angle units
Math.sin(Unit.new("90 deg"))        #=> 1.0
Math.cos(Unit.new("180 deg"))       #=> -1.0
Math.tan(Unit.new("45 deg"))        #=> approximately 1.0

# Works with different angle units
Math.sin(Unit.new("1.571 rad"))     #=> 1.0 (approximately π/2)
Math.cos(Unit.new("3.14159 rad"))   #=> -1.0 (approximately π)

# Inverse functions return Unit objects in radians for Unit inputs
Math.asin(Unit.new(0.5))             #=> approximately 0.524 rad (30°)
Math.atan(Unit.new(1))               #=> approximately 0.785 rad (45°)
Math.acos(Unit.new(0))               #=> approximately 1.571 rad (90°)
Math.asin(0.5)                       #=> approximately 0.524 (Float)

# Root functions preserve dimensional analysis
Math.sqrt(Unit.new("4 m^2"))        #=> Unit.new("2 m")
Math.cbrt(Unit.new("27 m^3"))       #=> Unit.new("3 m")
Math.sqrt(Unit.new("9 kg^2*m^2/s^2")) #=> Unit.new("3 kg*m/s")

# Hypot for distance calculations (Pythagorean theorem)
Math.hypot(Unit.new("3 m"), Unit.new("4 m"))     #=> Unit.new("5 m")
Math.hypot(Unit.new("30 cm"), Unit.new("40 cm")) #=> Unit.new("50 cm")

# atan2 for converting Cartesian to polar coordinates
Math.atan2(Unit.new("1 m"), Unit.new("1 m"))     #=> approximately 0.785 rad (45°)
Math.atan2(Unit.new("1 m"), Unit.new("0 m"))     #=> approximately 1.571 rad (90°)

# Logarithmic functions use the scalar of a Unit
Math.log10(Unit.new("100"))         #=> 2.0
Math.log(Unit.new("2.718"))         #=> 1.0 (natural log, approximately)
Math.log(Unit.new("8"), 2)          #=> 3.0 (log base 2)
```

**Note:** Trigonometric functions require angular or dimensionless inputs;
incompatible units such as meters raise an error. Roots require dimensional
exponents divisible by the root degree. Logarithms use the scalar without
checking its units.

### Temperatures

Ruby-units makes a distinction between a temperature (which technically is a
property) and degrees of temperature (which temperatures are measured in).

Temperature units (i.e., 'tempK') can be converted back and forth, and will take
into account the differences in the zero points of the various scales.
Differential temperature (e.g., Unit.new('100 degC')) units behave like most
other units.

```ruby
Unit.new('37 tempC').convert_to('tempF')   #=> 98.6 tempF
```

Ruby-units will raise an exception if you attempt to create a temperature unit
that would fall below absolute zero.

Unit math on temperatures is fairly limited.

```ruby
Unit.new('100 tempC') + Unit.new('10 degC')   # '110 tempC'.to_unit
Unit.new('100 tempC') - Unit.new('10 degC')   # '90 tempC'.to_unit
Unit.new('100 tempC') + Unit.new('50 tempC')  # exception (can't add two temperatures)
Unit.new('100 tempC') - Unit.new('50 tempC')  # '50 degC'.to_unit
Unit.new('50 tempC')  - Unit.new('100 tempC') # '-50 degC'.to_unit
Unit.new('100 tempC') * scalar                # '100*scalar tempC'.to_unit
Unit.new('100 tempC') / scalar                # '100/scalar tempC'.to_unit
Unit.new('100 tempC') * unit                  # exception
Unit.new('100 tempC') / unit                  # exception
Unit.new('100 tempC') ** N                    # exception

Unit.new('100 tempC').convert_to('degC')  #=> Unit.new('100 degC')
```

This conversion references the 0 point on the scale of the temperature unit

```ruby
Unit.new('100 degC').convert_to('tempC')  #=> '-173.15 tempC'.to_unit
```

These conversions are always interpreted as being relative to absolute zero.
Conversions are probably better done like this...

```ruby
Unit.new('0 tempC') + Unit.new('100 degC') #=> Unit.new('100 tempC')
```

### Defining Units

It is possible to define new units or redefine existing ones.

> **Warning:** Definitions are mutable global state. Changing or removing them
> can affect existing Units and invalidate Hash/Set keys; dependent definitions
> are not automatically recalculated. Prefer configuring definitions before
> using Units. The planned [immutability contract](#value-objects-and-immutability)
> will restrict these changes, but those restrictions are not yet implemented.

#### Define New Unit

The easiest approach is to define a unit in terms of other units using the block
form.

```ruby
Unit.define("customlength") do |definition|
  definition.definition   = Unit.new("1.7 m")
  definition.aliases      = %w{customlength clength}
  definition.display_name = "customlength"
end
```

You can also create a unit definition directly and pass it to `Unit.define`:

```ruby
unit_definition = Unit::Definition.new("customtime") do |definition|
  definition.definition = Unit.new("2 s")
  definition.aliases = %w{customtime ctimeunit}
  definition.display_name = "customtime"
end
Unit.define(unit_definition)
```

For more control, you can set the unit attributes explicitly:

```ruby
Unit.define("electron-volt") do |ev|
  ev.aliases      = %w{eV electron-volt electron_volt}
  ev.scalar       = 1.602e-19
  ev.kind         = :energy
  ev.numerator    = %w{<kilogram> <meter> <meter>}
  ev.denominator  = %w{<second> <second>}
  ev.display_name = "electron-volt"
end
```

#### Redefine Existing Unit

Redefining a unit allows the user to change a single aspect of a definition
without having to re-create the entire definition. This is useful for changing
display names, adding aliases, etc.

```ruby
Unit.redefine!("cup") do |cup|
  cup.display_name  = "cup"
end
```

### Useful methods

1. `scalar` will return the numeric portion of the unit without the attached
   units
2. `base_scalar` will return the scalar in base units (SI)
3. `units` will return the name of the units (without the scalar)
4. `base` will return the unit converted to base units (SI)
5. `best_prefix` returns a unit scaled with an appropriate prefix for human
   readability (e.g., '1000 m' becomes '1 km'); it may return the original

### Storing in a database

Units can be stored in a database as either the string representation or in two
separate columns defining the scalar and the units. Note that if sorting by
units is desired you will want to ensure that you are storing the scalars in a
consistent unit (i.e, the base units).

### Namespaced Class

Sometimes the default class 'Unit' may conflict with other gems or applications.
Internally ruby-units defines itself using the RubyUnits namespace. The actual
class of a unit is the RubyUnits::Unit. For simplicity and backwards
compatibility, the `::Unit` class is defined as an alias to `::RubyUnits::Unit`.

To load ruby-units without this alias...

```ruby
require 'ruby_units/namespaced'
```

When using bundler...

```ruby
gem 'ruby-units', require: 'ruby_units/namespaced'
```

Note: when using the namespaced version, the `Unit.new('unit string')` helper
will not be defined.

### Configuration

Configuration options can be set like:

```ruby
RubyUnits.configure do |config|
  config.format = :rational
  config.separator = :none
  config.default_precision = 0.001
end
```

#### Configuration Options

| Option              | Description               | Valid values                | Default     |
| ------------------- | ------------------------- | --------------------------- | ----------- |
| `format`            | Output format             | `:rational`, `:exponential` | `:rational` |
| `separator`         | Output separator          | `:space`, `:none`           | `:space`    |
| `default_precision` | Rationalization precision | Positive number             | `0.0001`    |
| `use_bigdecimal`    | BigDecimal parsing        | `true`, `false`             | `false`     |

The `:rational` format produces `3 m/s^2`; `:exponential` produces `3 m*s^-2`.
The `:space` separator produces `3 m/s`; `:none` produces `3m/s`.
`default_precision` controls rationalization of fractional values in output. To
enable `use_bigdecimal`, first use `require 'bigdecimal'`.

#### Configuration Examples

```ruby
# Change output format to exponential notation
RubyUnits.configure do |config|
  config.format = :exponential
end
Unit.new("1 m/s^2").to_s  # => "1 m*s^-2"

# Remove spaces between numbers and units
RubyUnits.configure do |config|
  config.format = :rational
  config.separator = :none
end
Unit.new("1 m/s").to_s  # => "1m/s"

# Adjust precision for rational number conversion
RubyUnits.configure do |config|
  config.default_precision = 0.001
end

# Reset to defaults
RubyUnits.reset
```

**Note:** Boolean values (`true`/`false`) for `separator` are deprecated but
still supported for backward compatibility. Use `:space` instead of `true` and
`:none` instead of `false`.

### NOTES

#### Performance vs. Accuracy

Ruby units was originally intended to provide a robust and accurate way to do
arbitrary unit conversions. In some cases, these conversions can result in the
creation and garbage collection of a lot of intermediate objects during
calculations. This in turn can have a negative impact on performance. The design
of ruby-units has emphasized accuracy over speed. YMMV if you are doing a lot of
math involving units. Repeatable performance and memory baselines are available
in [benchmark/](benchmark/).

## Deprecations

- `RubyUnits::Unit.parse_into_numbers_and_units` is deprecated. Use `Unit.new`
  to parse quantities and access their scalar and units; parsing results can
  differ.
- `RubyUnits::Unit::ANY_NUMBER` and `RubyUnits::Unit::ANY_NUMBER_REGEX` are
  deprecated.
- `Unit#signature` is deprecated. Use `compatible?` to compare units or `kind`
  for a named classification; do not persist signature values.
- Boolean `separator` configuration values are deprecated. Use `:space` instead
  of `true` and `:none` instead of `false`.

## Deprecations

The following are deprecated and currently emit warnings:

- **`Unit#signature`:** The numeric signature is an internal dimensional
  encoding whose values can change; relying on or persisting it is unsafe.
  Use `compatible?` to compare dimensions or `kind` for a named classification.
  There is no direct replacement for persisting the numeric signature. No
  removal release has been specified.
- **Boolean `separator` configuration:** `true` and `false`, whether passed to
  `RubyUnits::Configuration.new(separator: ...)` or assigned to
  `config.separator`, are deprecated in favor of clearer named settings. Use
  `:space` instead of `true` and `:none` instead of `false`. No removal release
  has been specified.

### Planned deprecation

- **`Unit#copy`:** This method mutates an existing Unit, which can invalidate
  Hash/Set keys and leave formatted output stale. It is not deprecated yet, but
  is planned to be deprecated before removal in a major release. Construct a
  new value with `Unit.new(other)` and replace the caller's reference instead;
  this does not mutate other references, and the new Unit may currently share
  mutable internal data.

## Support Policy

Only currently maintained versions of ruby and jruby are supported.

## License

[![FOSSA Status](https://app.fossa.io/api/projects/git%2Bgithub.com%2Folbrich%2Fruby-units.svg?type=large)](https://app.fossa.io/projects/git%2Bgithub.com%2Folbrich%2Fruby-units?ref=badge_large)
