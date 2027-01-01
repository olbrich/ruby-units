# frozen_string_literal: true

require "ruby_units/parse"
require "bigdecimal"

RSpec.describe RubyUnits::Parse do
  describe ".rational" do
    it "parses simple fractions" do
      expect(described_class.rational("3/4")).to eq(Rational(3, 4))
    end

    it "parses whole numbers" do
      expect(described_class.rational("5")).to eq(Rational(5, 1))
    end

    it "parses mixed numbers" do
      expect(described_class.rational("1 1/2")).to eq(Rational(3, 2))
    end

    it "parses negative mixed numbers" do
      expect(described_class.rational("-1 1/2")).to eq(Rational(-3, 2))
    end

    it "parses 1-1/2" do
      expect(described_class.rational("1-1/2")).to eq(Rational(3, 2))
    end

    it "parses fractions with spaces" do
      expect { described_class.rational(" 3 / 4 ") }.to raise_error(ArgumentError)
    end

    it "does not parse negative fractions with spaces" do
      expect { described_class.rational(" -3 / 4 ") }.to raise_error(ArgumentError)
    end

    it "parses -1-1/2" do
      expect(described_class.rational("-1-1/2")).to eq(Rational(-3, 2))
    end

    it "parses negative fractions" do
      expect(described_class.rational("-3/4")).to eq(Rational(-3, 4))
    end

    it "parses negative whole numbers" do
      expect(described_class.rational("-5")).to eq(Rational(-5, 1))
    end

    it "parses zero" do
      expect(described_class.rational("0")).to eq(Rational(0, 1))
    end

    it "does not parse invalid strings" do
      expect { described_class.rational("abc") }.to raise_error(ArgumentError)
    end

    it "parses 0/1" do
      expect(described_class.rational("0/1")).to eq(Rational(0, 1))
    end

    it "does not parse empty string" do
      expect { described_class.rational("") }.to raise_error(ArgumentError)
    end

    it "does not parse nil" do
      expect { described_class.rational(nil) }.to raise_error(ArgumentError)
    end

    it "does not parse 1/0" do
      expect { described_class.rational("1/0") }.to raise_error(ZeroDivisionError)
    end

    it "does not parse 1//2" do
      expect { described_class.rational("1//2") }.to raise_error(ArgumentError)
    end

    it "does not parse 1--1/2" do
      expect { described_class.rational("1--1/2") }.to raise_error(ArgumentError)
    end

    it "does not parse 1-+1/2" do
      expect { described_class.rational("1-+1/2") }.to raise_error(ArgumentError)
    end

    it "parses fractions with decimals" do
      expect(described_class.rational("3.5/4")).to eq(Rational(7, 8))
    end

    it "parses 1.5 1/2" do
      expect { described_class.rational("1.5 1/2") }.to raise_error(ArgumentError, 'invalid value for Integer(): "1.5"')
    end

    it "parses (3/4) (parentheses)" do
      expect(described_class.rational("(3/4)")).to eq(Rational(3, 4))
    end

    it "parses mixed fractions with underscores" do
      expect(described_class.rational("1_000/2")).to eq(Rational(500, 1))
    end

    it "parses mixed numbers with underscores in the whole part" do
      expect(described_class.rational("1_000 1/2")).to eq(Rational(2001, 2))
    end

    it "does not parse fractions with comma separators" do
      expect { described_class.rational("1,000/2") }.to raise_error(ArgumentError)
    end

    it "parses with spaces around a separator" do
      expect(described_class.rational("1 - 1/2")).to eq(Rational(3, 2))
    end
  end

  describe ".into_scalar_and_units" do
    it "splits number and unit" do
      expect(described_class.into_scalar_and_units("10 kg")).to eq([10, "kg"])
    end

    it "uses an implicit scalar of one when there is no leading number" do
      expect(described_class.into_scalar_and_units("  kg  ")).to eq([1, "kg"])
      expect(described_class.into_scalar_and_units("m2")).to eq([1, "m2"])
      expect(described_class.into_scalar_and_units("")).to eq([1, ""])
    end

    it "divides out a denominator quantity from an implicit scalar" do
      expect(described_class.into_scalar_and_units("mg/100 ml")).to eq([Rational(1, 100), "mg/ml"])
      expect { described_class.into_scalar_and_units("mg/0 ml") }.to raise_error(ZeroDivisionError)
    end

    it "handles decimals, scientific notation, and numbers without units" do
      expect(described_class.into_scalar_and_units(" -.25e+2m")).to eq([-25, "m"])
      expect(described_class.into_scalar_and_units("1.5")).to eq([1.5, ""])
      expect(described_class.into_scalar_and_units("1,234.50 m")).to eq([1234.5, "m"])
      expect(described_class.into_scalar_and_units("1,234.50")).to eq([1234.5, ""])
      expect(described_class.into_scalar_and_units("123456789012345678901 kg")).to eq(
        [123_456_789_012_345_678_901, "kg"]
      )
    end

    it "handles reciprocal units with an empty numerator" do
      expect(described_class.into_scalar_and_units("/2 s")).to eq([Rational(1, 2), "1/s"])
      expect(described_class.into_scalar_and_units("1 /2 s")).to eq([Rational(1, 2), "1/s"])
    end

    it "parses prefixed dollar amounts" do
      expect(described_class.into_scalar_and_units("$")).to eql([1, "USD"])
      expect(described_class.into_scalar_and_units(" $ 1,234.50 ")).to eql([1234.5, "USD"])
      expect(described_class.into_scalar_and_units("-$5")).to eql([-5, "USD"])
      expect(described_class.into_scalar_and_units("$-5")).to eql([-5, "USD"])
      expect(described_class.into_scalar_and_units("$1-1/2")).to eql([Rational(3, 2), "USD"])
    end

    it "parses complex dollar amounts and compound units" do
      expect(described_class.into_scalar_and_units("$1e-2/kg")).to eql([0.01, "USD/kg"])
      expect(described_class.into_scalar_and_units("$1+2i")).to eql([Complex(1, 2), "USD"])
      expect(described_class.into_scalar_and_units("$10 kg/4 m")).to eql([Rational(5, 2), "USD kg/m"])
    end

    it "rejects conflicting signs and zero denominators in dollar amounts" do
      expect { described_class.into_scalar_and_units("-$-5") }.to raise_error(ArgumentError)
      expect { described_class.into_scalar_and_units("$1/0") }.to raise_error(ZeroDivisionError)
      expect { described_class.into_scalar_and_units("$10 kg/0 m") }.to raise_error(ZeroDivisionError)
    end

    it "preserves non-finite numeric values" do
      expect(described_class.into_scalar_and_units("1e400 m")).to eq([Float::INFINITY, "m"])
      expect(described_class.into_scalar_and_units("1e400+0i ohm")).to eq([Complex(Float::INFINITY, 0), "ohm"])
    end

    it "parses simple and mixed fractions without losing precision" do
      expect(described_class.into_scalar_and_units("(3/4) m")).to eq([Rational(3, 4), "m"])
      expect(described_class.into_scalar_and_units("-1 - 1/2m")).to eq([Rational(-3, 2), "m"])
      expect(described_class.into_scalar_and_units("1_000 1/2 m")).to eq([Rational(2001, 2), "m"])
    end

    it "parses complex numbers and distinguishes inches from imaginary numbers" do
      expect(described_class.into_scalar_and_units("1e-2-3e+1iohm")).to eq([Complex(0.01, -30), "ohm"])
      expect(described_class.into_scalar_and_units("-2i m")).to eq([Complex(0, -2), "m"])
      expect(described_class.into_scalar_and_units("1im")).to eq([1, "im"])
      expect(described_class.into_scalar_and_units("1in")).to eq([1, "in"])
    end

    it "combines feet and fractional inches exactly" do
      expect(described_class.into_scalar_and_units(%(-5' 3/4"))).to eql([Rational(-81, 16), "ft"])
      expect(described_class.into_scalar_and_units(%(-5' 1 3/4"))).to eql([Rational(-247, 48), "ft"])
      expect(described_class.into_scalar_and_units(%(-0' 6"))).to eql([Rational(-1, 2), "ft"])
    end

    [
      "5 feet 6 inches", "5 feet 6 inch", "5ft 6in", "5 ft 6 in",
      %(5'6"), %(5' 6"), "5 ft, 6 in", %(5',6")
    ].each do |input|
      it "parses #{input.inspect} as feet and inches" do
        expect(described_class.into_scalar_and_units(input)).to eql([Rational(11, 2), "ft"])
      end
    end

    it "does not change other units" do
      expect(described_class.into_scalar_and_units("1 foot 0 inches")).to eql([1, "ft"])
      expect(described_class.into_scalar_and_units("5 ft")).to eq([5, "ft"])
      expect(described_class.into_scalar_and_units("5 ft 6 s")).to eq([5, "ft 6 s"])
    end

    it "accepts a comma before fractional inches" do
      expect(described_class.into_scalar_and_units(%(-5', 3/4"))).to eql([Rational(-81, 16), "ft"])
    end

    it "rejects a zero denominator in the inch component" do
      expect { described_class.into_scalar_and_units(%(5' 1/0")) }.to raise_error(ZeroDivisionError)
    end

    it "combines pounds and ounces exactly" do
      expect(described_class.into_scalar_and_units("6lbs 5oz")).to eql([Rational(101, 16), "lbs"])
      expect(described_class.into_scalar_and_units("-6 pounds, 5 3/4 ounces")).to eql([Rational(-407, 64), "lbs"])
      expect(described_class.into_scalar_and_units("-0 lb 8 oz")).to eql([Rational(-1, 2), "lbs"])
      expect(described_class.into_scalar_and_units("5 lbs")).to eq([5, "lbs"])
    end

    {
      "-6lbs 5oz" => Rational(-101, 16),
      "-6lbs 5 3/4oz" => Rational(-407, 64),
      "6lbs 5.5oz" => 6.34375,
      "-6 lbs, .5 oz" => -6.03125,
      "-4 lbs 12-1/2 oz" => Rational(-153, 32)
    }.each do |input, scalar|
      it "parses #{input.inspect} as pounds and ounces" do
        expect(described_class.into_scalar_and_units(input)).to eql([scalar, "lbs"])
      end
    end

    it "combines stone and pounds exactly" do
      expect(described_class.into_scalar_and_units("14 stone 4")).to eql([Rational(100, 7), "stone"])
      expect(described_class.into_scalar_and_units("-14 st, 4 1/2 lbs")).to eql([Rational(-401, 28), "stone"])
      expect(described_class.into_scalar_and_units("2 st 14 lb")).to eql([3, "stone"])
    end

    {
      "14 st 4" => Rational(100, 7),
      "14 stone, 4 pounds" => Rational(100, 7),
      "-14 stone, 4 pounds" => Rational(-100, 7),
      "14 st, 4 lbs" => Rational(100, 7),
      "14 stone 4.5" => 14.321428571428571,
      "-14 stone 4.5 lbs" => -14.321428571428571,
      "-14 stone, 4 1/2 lbs" => Rational(-401, 28)
    }.each do |input, scalar|
      it "parses #{input.inspect} as stone and pounds" do
        expect(described_class.into_scalar_and_units(input)).to eql([scalar, "stone"])
      end
    end

    it "parses clock durations as exact hours" do
      expect(described_class.into_scalar_and_units("1:23")).to eql([Rational(83, 60), "h"])
      expect(described_class.into_scalar_and_units("1:23:45")).to eql([Rational(67, 48), "h"])
      expect(described_class.into_scalar_and_units("1:23:45.67")).to eql([Rational(502_567, 360_000), "h"])
      expect(described_class.into_scalar_and_units("1:23:45.200")).to eql([Rational(12_563, 9_000), "h"])
      expect(described_class.into_scalar_and_units("-0:30")).to eql([Rational(-1, 2), "h"])
      expect(described_class.into_scalar_and_units("1:00")).to eql([1, "h"])
    end

    it "rejects zero denominators in compound measurements" do
      expect { described_class.into_scalar_and_units("6 lbs 1/0 oz") }.to raise_error(ZeroDivisionError)
      expect { described_class.into_scalar_and_units("1 st 1/0 lb") }.to raise_error(ZeroDivisionError)
    end

    it "divides out numbers in the unit denominator" do
      expect(described_class.into_scalar_and_units("5 mg/100 ml")).to eq([Rational(1, 20), "mg/ml"])
      expect(described_class.into_scalar_and_units("5mg/100ml")).to eq([Rational(1, 20), "mg/ml"])
      expect(described_class.into_scalar_and_units("1/2 mg/4 ml")).to eq([Rational(1, 8), "mg/ml"])
      expect(described_class.into_scalar_and_units("1 m/2")).to eq([Rational(1, 2), "m"])
      expect(described_class.into_scalar_and_units("2 m/s^2")).to eq([2, "m/s^2"])
    end

    it "rejects nil and zero denominators" do
      expect { described_class.into_scalar_and_units(nil) }.to raise_error(ArgumentError)
      expect { described_class.into_scalar_and_units("1/0 m") }.to raise_error(ZeroDivisionError)
      expect { described_class.into_scalar_and_units("1 m/0.0 s") }.to raise_error(ZeroDivisionError)
    end

    context "when BigDecimal is configured" do
      around do |example|
        configuration = RubyUnits.configuration
        previous = configuration.use_bigdecimal
        configuration.use_bigdecimal = true
        example.run
      ensure
        configuration.use_bigdecimal = previous
      end

      it "uses BigDecimal for decimal components" do
        expect(described_class.into_scalar_and_units("1.5 mg/4 ml")).to eql([BigDecimal("0.375"), "mg/ml"])
      end

      it "uses BigDecimal for prefixed dollar amounts" do
        expect(described_class.into_scalar_and_units("$1,234.50")).to eql([BigDecimal("1234.50"), "USD"])
      end

      it "uses BigDecimal for complex components" do
        scalar, = described_class.into_scalar_and_units("0.1+0.2i ohm")
        expect(scalar.real).to eql(BigDecimal("0.1"))
        expect(scalar.imaginary).to eql(BigDecimal("0.2"))
      end

      it "uses BigDecimal for decimal inch components" do
        expect(described_class.into_scalar_and_units(%(5' 1.5"))).to eql([BigDecimal("5.125"), "ft"])
      end

      it "uses BigDecimal for decimal ounce components" do
        expect(described_class.into_scalar_and_units("6 lbs 1.5 oz")).to eql([BigDecimal("6.09375"), "lbs"])
        expect(described_class.into_scalar_and_units("-6 lbs, .5 oz")).to eql([BigDecimal("-6.03125"), "lbs"])
      end

      it "keeps clock fractions exact" do
        expect(described_class.into_scalar_and_units("1:23:45.67")).to eql([Rational(502_567, 360_000), "h"])
      end
    end
  end

  describe "ANY_NUMBER_REGEXP" do
    it "exposes the original numeric text in a type-specific named capture" do
      pattern = described_class::ANY_NUMBER_REGEXP
      expect(pattern.match("1+2i ohm")[:complex]).to eq("1+2i")
      expect(pattern.match("1 - 1/2 m")[:rational]).to eq("1 - 1/2")
      expect(pattern.match("1e-3kg")[:sci]).to eq("1e-3")
    end
  end
end
