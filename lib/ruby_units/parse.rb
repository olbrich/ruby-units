# frozen_string_literal: true

module RubyUnits
  # Parsing helper methods
  module Parse
    extend self

    MIXED_RATIONAL_RE = %r{
      (?<!^)       # ignore leading minus sign at start of string (e.g., "-1/2")
      (?<![eE])    # ignore minus sign in scientific notation (e.g., "1e-5")
      (?:
        \s+-\s+    # hyphen surrounded by spaces ("1 - 1/2")
        | \s+      # or whitespace ("1 1/2")
        | -(?!-)   # or a single hyphen not followed by another hyphen ("1-1/2")
      )
    }x
    private_constant :MIXED_RATIONAL_RE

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
      parts = str.split(MIXED_RATIONAL_RE)

      case parts
      in [frac]
        Rational(frac)
      in [whole, frac]
        mixed_rational(whole, frac, str)
      else
        invalid_rational!(str)
      end
    end

    private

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
