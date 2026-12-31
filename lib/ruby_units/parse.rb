# frozen_string_literal: true

module RubyUnits
  # Parsing helper methods
  module Parse
    module_function

    # convert a string to a rational number, also handles improper fractions
    # "3/4" => Rational(3,4)
    # "5" => Rational(5,1)
    # "1 1/2" => Rational(3,2)
    # "-1 1/2" => Rational(-3,2)
    # "1-1/2" => Rational(3,2)
    #
    # @param str [String]
    # @return [Rational]
    # @raise [ArgumentError] if the string is not a valid rational number
    def rational(str)
      # split into whole and fraction parts, won't match scientific notation.
      parts = str.to_s.strip.split(/(?<!^)(?<![eE])(?:\s+-\s+|\s+|-(?!-))/)

      case parts.size
      when 1
        Rational(parts[0])
      when 2
        whole, frac = parts
        raise ArgumentError, "invalid format: #{str.inspect}" if frac.start_with?("+", "-")

        whole.start_with?("-") ? Rational(whole) - Rational(frac) : Rational(whole) + Rational(frac)
      else
        raise ArgumentError, "invalid format: #{str.inspect}"
      end
    end
  end
end
