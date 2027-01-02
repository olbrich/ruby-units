# frozen_string_literal: true

require "spec_helper"

RSpec.describe "Parsing" do
  describe "Parsing numbers" do
    context "with a dollar prefix" do
      around do |example|
        caches = [RubyUnits::Unit.cached, RubyUnits::Unit.base_unit_cache]
        previous = caches.map { |cache| cache.data.dup }
        caches.each(&:clear)
        example.run
      ensure
        caches.zip(previous).each { |cache, data| cache.data.replace(data) }
      end

      it "parses amounts without recursive caching" do
        expect(RubyUnits::Unit.new("$5")).to have_attributes(scalar: 5, units: "USD")
        expect(RubyUnits::Unit.new(" $ 1,234.50 ")).to have_attributes(scalar: 1234.5, units: "USD")
        expect(RubyUnits::Unit.new("-$1-1/2")).to have_attributes(scalar: -3/2r, units: "USD")
        expect(RubyUnits::Unit.new("$1e-2/kg")).to have_attributes(scalar: 0.01, units: "USD/kg")
        expect(RubyUnits::Unit.new("$1+2i")).to have_attributes(scalar: Complex(1, 2), units: "USD")
        expect(RubyUnits::Unit.new("$10 kg/4 m")).to have_attributes(scalar: 5/2r, units: "USD*kg/m")
      end

      it "leaves cached currency units independent of the parsed amount" do
        RubyUnits::Unit.new("$5")
        expect(RubyUnits::Unit.new("1 USD")).to have_attributes(scalar: 1, units: "USD")
        expect(RubyUnits::Unit.new("$10")).to have_attributes(scalar: 10, units: "USD")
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

        it "preserves decimal precision" do
          expect(RubyUnits::Unit.new("$1,234.50").scalar).to eql(BigDecimal("1234.50"))
        end

        it "preserves decimal precision in complex amounts" do
          scalar = RubyUnits::Unit.new("$0.1+0.2i").scalar
          expect(scalar.real).to eql(BigDecimal("0.1"))
          expect(scalar.imaginary).to eql(BigDecimal("0.2"))
        end
      end
    end

    context "with Integers" do
      it { expect(RubyUnits::Unit.new("1")).to have_attributes(scalar: 1) }
      it { expect(RubyUnits::Unit.new("-1")).to have_attributes(scalar: -1) }
      it { expect(RubyUnits::Unit.new("+1")).to have_attributes(scalar: 1) }
      it { expect(RubyUnits::Unit.new("01")).to have_attributes(scalar: 1) }
      it { expect(RubyUnits::Unit.new("1,000")).to have_attributes(scalar: 1000) }
      it { expect(RubyUnits::Unit.new("1_000")).to have_attributes(scalar: 1000) }
      it { expect(RubyUnits::Unit.new("1,234.50 m")).to have_attributes(scalar: 1234.5, units: "m") }
      it { expect(RubyUnits::Unit.new("1,234.50")).to have_attributes(scalar: 1234.5) }
    end

    context "with Decimals" do
      # NOTE: that since this float is the same as an integer, the integer is returned
      it { expect(RubyUnits::Unit.new("1.0").scalar).to be(1) }
      it { expect(RubyUnits::Unit.new("-1.0").scalar).to be(-1) }

      it { expect(RubyUnits::Unit.new("1.1").scalar).to be(1.1) }
      it { expect(RubyUnits::Unit.new("-1.1").scalar).to be(-1.1) }
      it { expect(RubyUnits::Unit.new("+1.1").scalar).to be(1.1) }
      it { expect(RubyUnits::Unit.new("0.1").scalar).to be(0.1) }
      it { expect(RubyUnits::Unit.new("-0.1").scalar).to be(-0.1) }
      it { expect(RubyUnits::Unit.new("+0.1").scalar).to be(0.1) }
      it { expect(RubyUnits::Unit.new(".1").scalar).to be(0.1) }
      it { expect(RubyUnits::Unit.new("-.1").scalar).to be(-0.1) }
      it { expect(RubyUnits::Unit.new("+.1").scalar).to be(0.1) }

      it { expect { RubyUnits::Unit.new("0.1.") }.to raise_error(ArgumentError) }
      it { expect { RubyUnits::Unit.new("-0.1.") }.to raise_error(ArgumentError) }
      it { expect { RubyUnits::Unit.new("+0.1.") }.to raise_error(ArgumentError) }
    end

    context "with a number in the denominator" do
      it { expect(RubyUnits::Unit.new("60 mi/2 h")).to have_attributes(scalar: 30, units: "mi/h") }
      it { expect(RubyUnits::Unit.new("10 mg/4 ml")).to have_attributes(scalar: 5/2r, units: "mg/ml") }
      it { expect(RubyUnits::Unit.new("-10 mg/4 ml")).to have_attributes(scalar: -5/2r, units: "mg/ml") }
      it { expect(RubyUnits::Unit.new("10.0 mg/4.0 ml")).to have_attributes(scalar: 5/2r, units: "mg/ml") }
      it { expect(RubyUnits::Unit.new("10 mg/2.5 ml")).to have_attributes(scalar: 4, units: "mg/ml") }
      it { expect(RubyUnits::Unit.new("1/2 mg/3 ml")).to have_attributes(scalar: 1/6r, units: "mg/ml") }
      it { expect(RubyUnits::Unit.new("mg/4 ml")).to have_attributes(scalar: 1/4r, units: "mg/ml") }
      it { expect(RubyUnits::Unit.new("1 m/2")).to have_attributes(scalar: 1/2r, units: "m") }
      it { expect(RubyUnits::Unit.new("/2 s")).to have_attributes(scalar: 1/2r, units: "1/s") }
      it { expect(RubyUnits::Unit.new("1 /2 s")).to have_attributes(scalar: 1/2r, units: "1/s") }
      it { expect(RubyUnits::Unit.new("10 mg/4 ml")).to eq(RubyUnits::Unit.new("10 mg") / RubyUnits::Unit.new("4 ml")) }
      it { expect { RubyUnits::Unit.new("10 mg/0 ml") }.to raise_error(ZeroDivisionError) }
    end

    context "with Fractions" do
      it { expect(RubyUnits::Unit.new("1/1").scalar).to be(1) }
      it { expect(RubyUnits::Unit.new("-1/1").scalar).to be(-1) }
      it { expect(RubyUnits::Unit.new("+1/1").scalar).to be(1) }

      # NOTE: eql? is used here because two equivalent Rational objects are not the same object, unlike Integers
      it { expect(RubyUnits::Unit.new("1/2").scalar).to eql(1/2r) }
      it { expect(RubyUnits::Unit.new("-1/2").scalar).to eql(-1/2r) }
      it { expect(RubyUnits::Unit.new("+1/2").scalar).to eql(1/2r) }
      it { expect(RubyUnits::Unit.new("(1/2)").scalar).to eql(1/2r) }
      it { expect(RubyUnits::Unit.new("(-1/2)").scalar).to eql(-1/2r) }
      it { expect(RubyUnits::Unit.new("(+1/2)").scalar).to eql(1/2r) }

      # mixed fractions
      it { expect(RubyUnits::Unit.new("1 1/2").scalar).to eq(3/2r) }
      it { expect(RubyUnits::Unit.new("-1 1/2").scalar).to eq(-3/2r) }
      it { expect(RubyUnits::Unit.new("+1 1/2").scalar).to eq(3/2r) }
      it { expect(RubyUnits::Unit.new("1-1/2").scalar).to eq(3/2r) }
      it { expect(RubyUnits::Unit.new("-1-1/2").scalar).to eq(-3/2r) }
      it { expect(RubyUnits::Unit.new("+1-1/2").scalar).to eq(3/2r) }
      it { expect(RubyUnits::Unit.new("1 2/2").scalar).to eq(2) } # weird, but not wrong
      it { expect(RubyUnits::Unit.new("1 3/2").scalar).to eq(5/2r) } # weird, but not wrong
      it { expect { RubyUnits::Unit.new("1.5 1/2") }.to raise_error(ArgumentError, 'invalid value for Integer(): "1.5"') }
      it { expect(RubyUnits::Unit.new("1.5/2")).to eq(3/4r) }
      it { expect(RubyUnits::Unit.new("1/2.5")).to eq(2/5r) }
    end

    context "with Scientific Notation" do
      it { expect(RubyUnits::Unit.new("1e0").scalar).to be(1) }
      it { expect(RubyUnits::Unit.new("-1e0").scalar).to be(-1) }
      it { expect(RubyUnits::Unit.new("+1e0").scalar).to be(1) }
      it { expect(RubyUnits::Unit.new("1e1").scalar).to be(10) }
      it { expect(RubyUnits::Unit.new("-1e1").scalar).to be(-10) }
      it { expect(RubyUnits::Unit.new("+1e1").scalar).to be(10) }
      it { expect(RubyUnits::Unit.new("1e-1").scalar).to be(0.1) }
      it { expect(RubyUnits::Unit.new("-1e-1").scalar).to be(-0.1) }
      it { expect(RubyUnits::Unit.new("+1e-1").scalar).to be(0.1) }
      it { expect(RubyUnits::Unit.new("1E+1").scalar).to be(10) }
      it { expect(RubyUnits::Unit.new("-1E+1").scalar).to be(-10) }
      it { expect(RubyUnits::Unit.new("+1E+1").scalar).to be(10) }
      it { expect(RubyUnits::Unit.new("1E-1").scalar).to be(0.1) }
      it { expect(RubyUnits::Unit.new("-1E-1").scalar).to be(-0.1) }
      it { expect(RubyUnits::Unit.new("+1E-1").scalar).to be(0.1) }
      it { expect(RubyUnits::Unit.new("1.0e2").scalar).to be(100) }
      it { expect(RubyUnits::Unit.new(".1e2").scalar).to be(10) }
      it { expect(RubyUnits::Unit.new("0.1e2").scalar).to be(10) }
      it { expect { RubyUnits::Unit.new("0.1e2.5") }.to raise_error(ArgumentError) }
    end

    context "with Complex numbers" do
      it { expect(RubyUnits::Unit.new("1+1i").scalar).to eql(Complex(1, 1)) }
      it { expect(RubyUnits::Unit.new("1i").scalar).to eql(Complex(0, 1)) }
      it { expect(RubyUnits::Unit.new("-1i").scalar).to eql(Complex(0, -1)) }
      it { expect(RubyUnits::Unit.new("-1+1i").scalar).to eql(Complex(-1, 1)) }
      it { expect(RubyUnits::Unit.new("+1+1i").scalar).to eql(Complex(1, 1)) }
      it { expect(RubyUnits::Unit.new("1-1i").scalar).to eql(Complex(1, -1)) }
      it { expect(RubyUnits::Unit.new("-1.23-4.5i").scalar).to eql(Complex(-1.23, -4.5)) }
      it { expect(RubyUnits::Unit.new("1+0i").scalar).to be(1) }
    end
  end

  describe "Unit parsing" do
    before do
      RubyUnits::Unit.define("m2") do |m2|
        m2.definition = RubyUnits::Unit.new("meter^2")
        m2.aliases = %w[m2 meter2 square_meter square-meter]
      end
    end

    it {
      expect(RubyUnits::Unit.new("m2")).to have_attributes(scalar: 1,
                                                           numerator: %w[<m2>],
                                                           denominator: ["<1>"],
                                                           kind: :area)
    }

    # make sure that underscores in the unit name are handled correctly
    it { expect(RubyUnits::Unit.new("1_000 square_meter")).to eq(RubyUnits::Unit.new("1000 m^2")) }
  end

  describe ".parse_into_numbers_and_units" do
    it "warns with the replacement while preserving the existing result" do
      expect { expect(RubyUnits::Unit.parse_into_numbers_and_units("")).to eq([1, ""]) }
        .to output(/Unit\.parse_into_numbers_and_units is deprecated.*RubyUnits::Parse\.into_scalar_and_units/)
        .to_stderr
    end

    it "does not warn during ordinary unit construction" do
      expect { RubyUnits::Unit.new("1 kg") }
        .not_to output(/Unit\.parse_into_numbers_and_units is deprecated/).to_stderr
    end

    context "when deprecation warnings are enabled" do
      around do |example|
        previous = Warning[:deprecated]
        Warning[:deprecated] = true
        example.run
      ensure
        Warning[:deprecated] = previous
      end

      it "deprecates ANY_NUMBER without removing it" do
        expect { expect(RubyUnits::Unit::ANY_NUMBER).to be_a(Regexp) }
          .to output(/constant RubyUnits::Unit::ANY_NUMBER is deprecated/).to_stderr
      end

      it "deprecates ANY_NUMBER_REGEX without removing it" do
        expect { expect(RubyUnits::Unit::ANY_NUMBER_REGEX).to be_a(Regexp) }
          .to output(/constant RubyUnits::Unit::ANY_NUMBER_REGEX is deprecated/).to_stderr
      end
    end
  end
end
