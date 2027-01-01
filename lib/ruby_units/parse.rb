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
    DENOMINATOR_NUMBER_REGEXP = %r{\A(?<numerator_unit>[^/]+)/\s*(?<number>#{NUMERIC_TOKEN_REGEXP})(?<unit>.*)\z}m
    COMPLEX_PARTS_REGEXP = /
      \A(?:
        (?<real>#{SCI_NUMBER_REGEXP})(?<imaginary>[+-]#{UNSIGNED_NUMBER_REGEXP}) |
        (?<imaginary>#{SCI_NUMBER_REGEXP})
      )i\z
    /x
    private_constant :NUMBER_AT_START_REGEXP, :DENOMINATOR_NUMBER_REGEXP, :COMPLEX_PARTS_REGEXP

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
    # Denominator quantities are divided into the scalar, preserving their units.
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
    #
    # @param str [String]
    # @return [Array(Numeric, String)] scalar and units
    # @raise [ArgumentError] if the input is nil
    # @raise [ZeroDivisionError] if a denominator is zero
    def into_scalar_and_units(str)
      raise ArgumentError, "invalid format" unless str

      str = str.to_s
      match = NUMBER_AT_START_REGEXP.match(str)
      return divide_denominator(1, str.strip) unless match

      divide_denominator(number_from_match(match), match.post_match.strip)
    end

    private

    def divide_denominator(scalar, unit)
      match = DENOMINATOR_NUMBER_REGEXP.match(unit)
      return [normalize_number(scalar), unit] unless match

      units = match.values_at(:numerator_unit, :unit).map do |part|
        (part || raise(ArgumentError, "invalid denominator format")).strip
      end
      [normalize_number(scalar.quo(denominator_divisor(match))), units.reject(&:empty?).join("/")]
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
