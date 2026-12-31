require 'ruby_units/parse'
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
end
