# frozen_string_literal: true

require "date"

module RubyUnits
  # Extra methods for [::Date] to allow it to be used as a [RubyUnits::Unit]
  module Date
    # Add a duration to a date. Durations expressed in years, decades, or
    # centuries are converted to days and rounded. They are fixed-duration
    # approximations, not calendar-aware arithmetic.
    #
    # @example Add weeks to a date
    #   Date.today + Unit.new("1 week")  #=> Date 7 days in future
    #
    # @example Add months (converted to days)
    #   Date.new(2024, 1, 15) + Unit.new("1 month")  #=> Approximately 30 days later
    #
    # @example Add years (converted to days and rounded)
    #   Date.today + Unit.new("1 year")  #=> Approximately 365 days in future
    #
    # @param [RubyUnits::Unit, Object] other Duration to add or standard Ruby object for default behavior
    # @return [Date] A new Date object with the duration added
    def +(other)
      return super unless other.is_a?(RubyUnits::Unit)

      duration_in_days = convert_to_days(other)
      super(duration_in_days)
    end

    # Subtract a duration from a date. Durations expressed in years, decades,
    # or centuries are converted to days and rounded. They are fixed-duration
    # approximations, not calendar-aware arithmetic.
    #
    # @example Subtract weeks from a date
    #   Date.today - Unit.new("1 week")  #=> Date 7 days in past
    #
    # @example Subtract months (converted to days)
    #   Date.new(2024, 3, 15) - Unit.new("1 month")  #=> Approximately 30 days earlier
    #
    # @example Subtract years (converted to days and rounded)
    #   Date.today - Unit.new("1 year")  #=> Approximately 365 days in past
    #
    # @param [RubyUnits::Unit, Object] other Duration to subtract or standard Ruby object for default behavior
    # @return [Date, Numeric] A new Date object with duration subtracted, or days between dates if both are Dates
    def -(other)
      return super unless other.is_a?(RubyUnits::Unit)

      duration_in_days = convert_to_days(other)
      super(duration_in_days)
    end

    # Convert a Date object to a Unit representing its astronomical Julian day
    # (Date#ajd), expressed in days.
    #
    # @example Convert date to unit in days
    #   Date.today.to_unit  #=> Astronomical Julian day, expressed in days
    #
    # @example Convert date to unit and change units
    #   Date.today.to_unit('week')  #=> The same value expressed in weeks
    #   Date.today.to_unit('year')  #=> The same value expressed in years
    #
    # @param other [RubyUnits::Unit, String, nil] Optional target unit for conversion
    # @return [RubyUnits::Unit] A Unit object representing the date as a duration
    def to_unit(other = nil)
      other ? RubyUnits::Unit.new(self).convert_to(other) : RubyUnits::Unit.new(self)
    end

    # @return [String]
    def inspect
      to_s
    end

    private

    # Convert a unit to days, rounding durations expressed in years, decades,
    # or centuries. This does not account for varying calendar-year lengths.
    #
    # @param unit [RubyUnits::Unit] The duration unit to convert
    # @return [Numeric] The duration in days
    # :reek:UtilityFunction - Private helper method, state independence is acceptable
    def convert_to_days(unit)
      normalized_unit = if %w[y decade century].include?(unit.units)
                          unit.convert_to("d").round
                        else
                          unit.convert_to("day")
                        end
      normalized_unit.scalar
    end
  end
end

# @note Do this instead of Date.prepend(RubyUnits::Date) to avoid YARD warnings
# @see https://github.com/lsegal/yard/issues/1353
class Date
  prepend RubyUnits::Date
end
