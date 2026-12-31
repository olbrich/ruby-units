# frozen_string_literal: true

module RubyUnits
  # Parsing helper methods
  module Parse
    module_function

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
      # split into whole and fraction parts, won't match scientific notation.
      parts = str.split(/(?<!^)(?<![eE])(?:\s+-\s+|\s+|-(?!-))/)

      case parts.size
      when 1
        Rational(parts[0])
      when 2
        whole, frac = parts
        raise ArgumentError, "invalid format: #{str.inspect}" if frac.start_with?("+", "-")

        whole.start_with?("-") ? Integer(whole) - Rational(frac) : Integer(whole) + Rational(frac)
      else
        raise ArgumentError, "invalid format: #{str.inspect}"
      end
    end
  end
end
