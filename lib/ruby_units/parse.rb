# frozen_string_literal: true

require_relative "configuration"

module RubyUnits
  # Parsing helper methods
  # :reek:TooManyConstants - The regular expressions compose the numeric grammar.
  module Parse # rubocop:disable Metrics/ModuleLength
    extend self

    MIXED_RATIONAL_REGEXP = %r{
      (?<!^)       # ignore leading minus sign at start of string (e.g., "-1/2")
      (?<![eE])    # ignore minus sign in scientific notation (e.g., "1e-5")
      (?:
        \s+-\s+    # hyphen surrounded by spaces ("1 - 1/2")
        | \s+      # or whitespace ("1 1/2")
        | -(?!-)   # or a single hyphen not followed by another hyphen ("1-1/2")
      )
    }x
    private_constant :MIXED_RATIONAL_REGEXP

    DIGITS_REGEXP = /\d(?:_?\d)*/
    DECIMAL_REGEXP = /(?:#{DIGITS_REGEXP}(?:\.#{DIGITS_REGEXP})?|\.#{DIGITS_REGEXP})/
    UNSIGNED_NUMBER_REGEXP = /#{DECIMAL_REGEXP}(?:[eE][+-]?#{DIGITS_REGEXP})?/
    SCI_NUMBER_REGEXP = /[+-]?#{UNSIGNED_NUMBER_REGEXP}/
    FRACTION_REGEXP = %r{#{UNSIGNED_NUMBER_REGEXP}/#{UNSIGNED_NUMBER_REGEXP}}
    RATIONAL_BODY_REGEXP = /[+-]?(?:#{DIGITS_REGEXP}(?:\s+-\s+|\s+|-))?#{FRACTION_REGEXP}/
    RATIONAL_NUMBER_REGEXP = /(?:\(#{RATIONAL_BODY_REGEXP}\)|#{RATIONAL_BODY_REGEXP})/
    COMPLEX_NUMBER_REGEXP = /
      (?:#{SCI_NUMBER_REGEXP}[+-]#{UNSIGNED_NUMBER_REGEXP}i |
         #{SCI_NUMBER_REGEXP}i(?![[:alpha:]_]))
    /x
    NUMERIC_TOKEN_REGEXP = /(?:#{COMPLEX_NUMBER_REGEXP}|#{RATIONAL_NUMBER_REGEXP}|#{SCI_NUMBER_REGEXP})/
    private_constant :DIGITS_REGEXP, :DECIMAL_REGEXP, :UNSIGNED_NUMBER_REGEXP, :SCI_NUMBER_REGEXP,
                     :FRACTION_REGEXP, :RATIONAL_BODY_REGEXP, :RATIONAL_NUMBER_REGEXP, :COMPLEX_NUMBER_REGEXP,
                     :NUMERIC_TOKEN_REGEXP

    # Named captures expose the original numeric text and its type.
    #
    # @example
    #   match = RubyUnits::Parse::ANY_NUMBER_REGEXP.match("1-1/2 m")
    #   match[:rational] #=> "1-1/2"
    ANY_NUMBER_REGEXP = /
      (?<complex>#{COMPLEX_NUMBER_REGEXP}) |
      (?<rational>#{RATIONAL_NUMBER_REGEXP}) |
      (?<sci>#{SCI_NUMBER_REGEXP})
    /x

    NUMBER_AT_START_REGEXP = /\A\s*#{ANY_NUMBER_REGEXP}/
    DOLLAR_PREFIX_REGEXP = /\A\s*(?<prefix_sign>[+-]?)\$\s*(?<number>#{ANY_NUMBER_REGEXP})?/
    DENOMINATOR_NUMBER_REGEXP = %r{\A(?<numerator_unit>[^/]*)/\s*(?<number>#{NUMERIC_TOKEN_REGEXP})(?<unit>.*)\z}m
    COMPLEX_PARTS_REGEXP = /
      \A(?:
        (?<real>#{SCI_NUMBER_REGEXP})(?<imaginary>[+-]#{UNSIGNED_NUMBER_REGEXP}) |
        (?<imaginary>#{SCI_NUMBER_REGEXP})
      )i\z
    /x
    COMPOUND_PART_REGEXP = /(?:#{RATIONAL_NUMBER_REGEXP}|#{SCI_NUMBER_REGEXP})/
    FEET_AND_INCHES_REGEXP = /
      \A\s*(?<whole>[+-]?#{DIGITS_REGEXP})\s*(?:'|ft|feet|foot)
      [\s,]*(?<part>#{COMPOUND_PART_REGEXP})\s*(?:"|in(?:ch(?:es)?)?)\s*\z
    /x
    POUNDS_AND_OUNCES_REGEXP = /
      \A\s*(?<whole>[+-]?#{DIGITS_REGEXP})\s*(?:\#|lbs?|lbm|pound-mass|pounds?)
      [\s,]*(?<part>#{COMPOUND_PART_REGEXP})\s*(?:ozs?|ounces?)\s*\z
    /x
    STONE_AND_POUNDS_REGEXP = /
      \A\s*(?<whole>[+-]?#{DIGITS_REGEXP})\s*(?:sts?|stones?)
      [\s,]*(?<part>#{COMPOUND_PART_REGEXP})\s*(?:\#|lbs?|lbm|pound-mass|pounds?)?\s*\z
    /x
    CLOCK_REGEXP = /
      \A\s*(?<hours>[+-]?\d+):(?<minutes>\d+)(?::(?<seconds>\d+(?:\.\d+)?))?\s*\z
    /x
    COMPOUND_FORMATS = [
      [FEET_AND_INCHES_REGEXP, 12, "ft"],
      [POUNDS_AND_OUNCES_REGEXP, 16, "lbs"],
      [STONE_AND_POUNDS_REGEXP, 14, "stone"]
    ].freeze
    private_constant :NUMBER_AT_START_REGEXP, :DOLLAR_PREFIX_REGEXP, :DENOMINATOR_NUMBER_REGEXP, :COMPLEX_PARTS_REGEXP,
                     :COMPOUND_PART_REGEXP, :FEET_AND_INCHES_REGEXP, :POUNDS_AND_OUNCES_REGEXP,
                     :STONE_AND_POUNDS_REGEXP, :CLOCK_REGEXP, :COMPOUND_FORMATS

    # Parse a string to a rational number, also handles mixed fractions.
    # The whole part of a mixed fraction must be a valid integer.
    #
    # "3/4" => Rational(3,4)
    # "5" => Rational(5,1)
    # "1 1/2" => Rational(3,2)
    # "-1 1/2" => Rational(-3,2)
    # "1-1/2" => Rational(3,2)
    #
    # @param str [String]
    # @return [Rational]
    # @raise [ArgumentError] if the string is not a valid rational number
    # @raise [ZeroDivisionError] if the fraction has zero denominator
    def rational(str)
      # remove parentheses
      str = str.to_s.strip.delete("()")
      # split into whole and fraction parts.
      parts = str.split(MIXED_RATIONAL_REGEXP)

      case parts
      in [frac]
        Rational(frac)
      in [whole, frac]
        mixed_rational(whole, frac, str)
      else
        invalid_rational!(str)
      end
    end

    # Takes a string input and splits into scalar and units.
    # This method assumes that any text following a number is the unit and does not check it against defined units.
    # When no leading number is present, the scalar defaults to 1.
    # A leading dollar symbol is treated as USD, with a sign before or after it.
    # Denominator quantities are divided into the scalar, preserving their units.
    # Compound measurements may use a comma between their components.
    # Decimal and scientific values use Float or the configured BigDecimal mode.
    # A pure imaginary number must be separated from a unit starting with a
    # letter or underscore, so that "1in" remains one inch rather than 1i n.
    #
    # Examples:
    #  "10 kg" => [10, "kg"]
    #  "kg" => [1, "kg"]
    #  "1.5" => [1.5, ""]
    #  "1/2 m" => [Rational(1, 2), "m"]
    #  "1+1i ohm" => [Complex(1,1), "ohm"]
    #  "1-1/2 m" => [Rational(3, 2), "m"]
    #  "2.0 m" => [2, "m"]
    #  "2.1 m" => [2.1, "m"]
    #  "5 mg/100 ml" => [Rational(1, 20), "mg/ml"]
    #  "-5' 3/4\"" => [Rational(-81, 16), "ft"]
    #  "6 lbs 5 oz" => [Rational(101, 16), "lbs"]
    #  "14 stone 4 lbs" => [Rational(100, 7), "stone"]
    #  "1:30" => [Rational(3, 2), "h"]
    #  "$1.50" => [1.5, "USD"]
    #
    # @param str [String]
    # @return [Array(Numeric, String)] scalar and units
    # @raise [ArgumentError] if the input is nil
    # @raise [ZeroDivisionError] if a denominator is zero
    def into_scalar_and_units(str)
      raise ArgumentError, "invalid format" unless str

      str = str.to_s.gsub(/(?<=\d),(?=\d)/, "")
      compound = compound_scalar_and_units(str)
      return compound if compound

      scalar_and_units(str)
    end

    private

    def scalar_and_units(str)
      currency = DOLLAR_PREFIX_REGEXP.match(str.gsub(/(?<=\d),(?=\d)/, "")) if str.include?("$")
      return dollar_scalar_and_units(currency) if currency

      match = NUMBER_AT_START_REGEXP.match(str)
      return divide_denominator(1, str.strip) unless match

      divide_denominator(number_from_match(match), match.post_match.strip)
    end

    def dollar_scalar_and_units(match)
      suffix = match.post_match.strip
      units = suffix.start_with?("/") ? "USD#{suffix}" : ["USD", suffix].reject(&:empty?).join(" ")
      divide_denominator(dollar_scalar(match), units)
    end

    def dollar_scalar(match)
      validate_dollar_sign(match)
      scalar = match[:number] ? number_from_match(match) : 1
      match[:prefix_sign] == "-" ? -scalar : scalar
    end

    # :reek:FeatureEnvy - Sign validation compares the captured prefix and number.
    def validate_dollar_sign(match)
      return unless match[:number]&.start_with?("+", "-")

      raise ArgumentError, "invalid signs in dollar amount" unless match[:prefix_sign] == ""
    end

    def compound_scalar_and_units(str)
      clock = CLOCK_REGEXP.match(str)
      return clock_duration(clock) if clock

      compound_units(str)
    end

    def compound_units(str)
      COMPOUND_FORMATS.each do |pattern, divisor, unit|
        match = pattern.match(str)
        return compound_measure(match, divisor, unit) if match
      end
      nil
    end

    def compound_measure(match, divisor, unit)
      whole = match[:whole] || raise(ArgumentError, "invalid whole component")
      part = NUMBER_AT_START_REGEXP.match(match[:part]) || raise(ArgumentError, "invalid fractional component")
      compound_value(whole, number_from_match(part).quo(divisor), unit)
    end

    def clock_duration(match)
      hours = match[:hours] || raise(ArgumentError, "invalid clock hours")
      minutes = match[:minutes] || raise(ArgumentError, "invalid clock minutes")
      seconds = match[:seconds] || "0"
      fraction = Rational(minutes, 60) + Rational(seconds).quo(3600)
      compound_value(hours, fraction, "h")
    end

    def compound_value(whole_text, part, unit)
      whole = Integer(whole_text, 10)
      [normalize_number(whole_text.start_with?("-") ? -part + whole : part + whole), unit]
    end

    def divide_denominator(scalar, unit)
      match = DENOMINATOR_NUMBER_REGEXP.match(unit)
      return [normalize_number(scalar), unit] unless match

      numerator_unit = match[:numerator_unit]&.strip
      denominator_unit = match[:unit]&.strip
      raise ArgumentError, "invalid denominator format" if numerator_unit.nil? || denominator_unit.nil?

      numerator_unit = "1" if numerator_unit.empty?
      units = [numerator_unit, denominator_unit].reject(&:empty?).join("/")
      [normalize_number(scalar.quo(denominator_divisor(match))), units]
    end

    def denominator_divisor(match)
      number_match = NUMBER_AT_START_REGEXP.match(match[:number])
      raise ArgumentError, "invalid denominator format" unless number_match

      divisor = number_from_match(number_match)
      raise ZeroDivisionError, "divided by 0" if divisor.zero?

      divisor
    end

    def number_from_match(match)
      if (complex = match[:complex])
        complex_number(complex)
      elsif (fraction = match[:rational])
        rational(fraction)
      else
        decimal_number(match[:sci])
      end
    end

    def complex_number(str)
      parts = COMPLEX_PARTS_REGEXP.match(str)
      real, imaginary = parts&.values_at(:real, :imaginary)
      raise ArgumentError, "invalid complex number" unless imaginary

      Complex(real ? decimal_number(real) : 0, decimal_number(imaginary))
    end

    def decimal_number(str)
      return Integer(str, 10) if /\A[+-]?#{DIGITS_REGEXP}\z/.match?(str)

      RubyUnits.configuration.use_bigdecimal ? BigDecimal(str) : Float(str)
    end

    # :reek:UtilityFunction - Numeric normalization is a stateless parsing helper.
    def normalize_number(number)
      return number if number.is_a?(Complex) && !number.imaginary.zero?
      return number unless number.finite?

      integer = number.real.truncate
      integer == number ? integer : number
    end

    def mixed_rational(whole, frac, str)
      invalid_rational!(str) if frac.start_with?("+", "-")

      sign = whole.start_with?("-") ? -1 : 1
      Integer(whole) + (sign * Rational(frac))
    end

    def invalid_rational!(str)
      raise ArgumentError, "invalid format: #{str.inspect}"
    end
  end
end
