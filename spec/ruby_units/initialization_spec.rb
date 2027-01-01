# frozen_string_literal: true

RSpec.describe "initialization" do
  describe "Hash parameter validation" do
    context "with invalid scalar" do
      it "raises ArgumentError when scalar is not numeric" do
        expect { RubyUnits::Unit.new(scalar: "invalid", numerator: ["<meter>"], denominator: ["<second>"]) }
          .to raise_error(ArgumentError, ":scalar must be numeric")
      end

      it "raises ArgumentError when scalar is nil" do
        expect { RubyUnits::Unit.new(scalar: nil, numerator: ["<meter>"], denominator: ["<second>"]) }
          .to raise_error(ArgumentError, ":scalar must be numeric")
      end

      it "raises ArgumentError when scalar is an array" do
        expect { RubyUnits::Unit.new(scalar: [1, 2], numerator: ["<meter>"], denominator: ["<second>"]) }
          .to raise_error(ArgumentError, ":scalar must be numeric")
      end
    end

    context "with invalid numerator" do
      it "raises ArgumentError when numerator is not an array" do
        expect { RubyUnits::Unit.new(scalar: 1, numerator: "<meter>", denominator: ["<second>"]) }
          .to raise_error(ArgumentError, ":numerator must be an Array<String>")
      end

      it "raises ArgumentError when numerator contains non-strings" do
        expect { RubyUnits::Unit.new(scalar: 1, numerator: ["<meter>", 123], denominator: ["<second>"]) }
          .to raise_error(ArgumentError, ":numerator must be an Array<String>")
      end

      it "raises ArgumentError when numerator is nil" do
        expect { RubyUnits::Unit.new(scalar: 1, numerator: nil, denominator: ["<second>"]) }
          .to raise_error(ArgumentError, ":numerator must be an Array<String>")
      end

      it "raises ArgumentError when numerator is an Array-like object" do
        expect { RubyUnits::Unit.new(scalar: 1, numerator: Class.new(Array).new, denominator: ["<second>"]) }
          .to raise_error(ArgumentError, ":numerator must be an Array<String>")
      end

      it "raises ArgumentError when numerator is an array containing a string-like object" do
        expect { RubyUnits::Unit.new(scalar: 1, numerator: [Class.new(String).new], denominator: ["<second>"]) }
          .to raise_error(ArgumentError, ":numerator must be an Array<String>")
      end
    end

    context "with invalid denominator" do
      it "raises ArgumentError when denominator is not an array" do
        expect { RubyUnits::Unit.new(scalar: 1, numerator: ["<meter>"], denominator: "<second>") }
          .to raise_error(ArgumentError, ":denominator must be an Array<String>")
      end

      it "raises ArgumentError when denominator contains non-strings" do
        expect { RubyUnits::Unit.new(scalar: 1, numerator: ["<meter>"], denominator: [123, "<second>"]) }
          .to raise_error(ArgumentError, ":denominator must be an Array<String>")
      end

      it "raises ArgumentError when denominator is nil" do
        expect { RubyUnits::Unit.new(scalar: 1, numerator: ["<meter>"], denominator: nil) }
          .to raise_error(ArgumentError, ":denominator must be an Array<String>")
      end

      it "raises ArgumentError when denominator is an Array-like object" do
        expect { RubyUnits::Unit.new(scalar: 1, numerator: ["<meter>"], denominator: Class.new(Array).new) }
          .to raise_error(ArgumentError, ":denominator must be an Array<String>")
      end

      it "raises ArgumentError when denominator is an array containing a string-like object" do
        expect { RubyUnits::Unit.new(scalar: 1, numerator: ["<meter>"], denominator: [Class.new(String).new]) }
          .to raise_error(ArgumentError, ":denominator must be an Array<String>")
      end
    end

    context "with a supplied signature" do
      it "rejects a signature instead of trusting a caller-supplied value" do
        [nil, 1, 123, "invalid"].each do |signature|
          expect { RubyUnits::Unit.new(scalar: 1, numerator: ["<meter>"], signature: signature) }
            .to raise_error(ArgumentError, ":signature is not a public constructor option")
        end
      end
    end

    context "with valid hash parameters" do
      it "creates unit with all parameters" do
        unit = RubyUnits::Unit.new(scalar: 2, numerator: ["<meter>"], denominator: ["<second>"])
        expect(unit.scalar).to eq(2)
        expect(unit.units).to eq("m/s")
      end

      context "with mutable token inputs" do
        let(:numerator) { [+"<meter>"] }
        let(:denominator) { [+"<second>"] }
        let(:unit) { RubyUnits::Unit.new(scalar: 2, numerator: numerator, denominator: denominator) }

        it "does not freeze the caller's arrays or strings" do
          unit
          [numerator, denominator, numerator.first, denominator.first].each do |input|
            expect(input).not_to be_frozen
          end
        end

        it "preserves the unit and its hash lookup when the inputs change" do
          lookup = { unit => :value }
          numerator.first.replace("<second>")
          denominator.first.replace("<meter>")
          numerator.clear
          denominator.clear
          expect(unit.units).to eq("m/s")
          expect(lookup[RubyUnits::Unit.new("200 cm/s")]).to eq(:value)
        end
      end

      xcontext "with array and string subclasses" do
        let(:array_type) do
          Class.new(Array) do
            def map(*) = self
          end
        end
        let(:string_type) do
          Class.new(String) do
            def dup = self
          end
        end
        let(:token) { string_type.new("<meter>") }
        let(:numerator) { array_type.new([token]) }
        let(:unit) { RubyUnits::Unit.new(numerator: numerator) }

        it "owns their values without freezing the caller's objects" do
          unit
          expect(numerator).not_to be_frozen
          expect(token).not_to be_frozen
          token.replace("<second>")
          expect(unit.numerator).to eq(["<meter>"])
          expect(unit.numerator.first).to be_frozen
        end

        context "when dedup is overridden" do
          let(:string_type) do
            Class.new(String) do
              def dedup = self
            end
          end

          it "does not retain the caller's mutable string" do
            unit
            expect(token).not_to be_frozen
            token.replace("<second>")
            expect(unit.numerator).to eq(["<meter>"])
            expect(unit.numerator.first).to be_frozen
          end
        end
      end

      it "uses default scalar of 1 when not provided" do
        unit = RubyUnits::Unit.new(numerator: ["<meter>"], denominator: ["<second>"])
        expect(unit.scalar).to eq(1)
      end

      it "uses UNITY_ARRAY for numerator when not provided" do
        unit = RubyUnits::Unit.new(scalar: 5, denominator: ["<second>"])
        expect(unit.numerator).to eq(["<1>"])
      end

      it "uses UNITY_ARRAY for denominator when not provided" do
        unit = RubyUnits::Unit.new(scalar: 5, numerator: ["<meter>"])
        expect(unit.denominator).to eq(["<1>"])
      end
    end
  end

  describe "Array argument handling" do
    context "with arrays containing different argument types" do
      it "handles array with single Unit" do
        original = RubyUnits::Unit.new("5 m")
        unit = RubyUnits::Unit.new([original])
        expect(unit.scalar).to eq(5)
        expect(unit.units).to eq("m")
      end

      it "handles array with scalar and unit string" do
        unit = RubyUnits::Unit.new([3, "m"])
        expect(unit.scalar).to eq(3)
        expect(unit.units).to eq("m")
      end

      it "handles array with scalar, numerator array, and denominator array" do
        unit = RubyUnits::Unit.new([2, ["<meter>"], ["<second>"]])
        expect(unit.scalar).to eq(2)
        expect(unit.units).to eq("m/s")
      end

      it "handles array with scalar, numerator string, and denominator string" do
        unit = RubyUnits::Unit.new([2, "m^2", "s^2"])
        expect(unit.scalar).to eq(2)
        expect(unit.units).to eq("m^2/s^2")
      end

      it "raises error for array with nil first element" do
        expect { RubyUnits::Unit.new([nil, "m"]) }
          .to raise_error(ArgumentError, "Invalid Unit Format")
      end
    end
  end

  describe "special_format_regex" do
    it "matches temperature units" do
      expect(RubyUnits::Unit.special_format_regex).to match("tempK")
      expect(RubyUnits::Unit.special_format_regex).to match("tempF")
    end

    it "matches stone-pound format" do
      expect(RubyUnits::Unit.special_format_regex).to match("st 5 lbs")
    end

    it "matches pound-ounce format" do
      expect(RubyUnits::Unit.special_format_regex).to match("lbs 5 oz")
    end

    it "matches feet-inch format" do
      expect(RubyUnits::Unit.special_format_regex).to match("ft 5 in")
    end

    it "matches percentage" do
      expect(RubyUnits::Unit.special_format_regex).to match("%")
    end

    it "matches time format" do
      expect(RubyUnits::Unit.special_format_regex).to match("12:34:56")
    end

    it "matches complex numbers with units" do
      expect(RubyUnits::Unit.special_format_regex).to match("i m")
    end

    it "matches plus-minus format" do
      expect(RubyUnits::Unit.special_format_regex).to match("&plusmn;")
      expect(RubyUnits::Unit.special_format_regex).to match("+/-")
    end

    it "matches division with number" do
      expect(RubyUnits::Unit.special_format_regex).to match("m/5.5")
    end

    it "does not match regular units" do
      expect(RubyUnits::Unit.special_format_regex).not_to match("m")
      expect(RubyUnits::Unit.special_format_regex).not_to match("kg")
      expect(RubyUnits::Unit.special_format_regex).not_to match("m/s")
    end
  end

  describe "nil argument handling" do
    it "raises ArgumentError for nil as single argument" do
      expect { RubyUnits::Unit.new(nil) }
        .to raise_error(ArgumentError, "Invalid Unit Format")
    end
  end

  describe "three-argument initialization with arrays" do
    it "converts array numerator to string" do
      unit = RubyUnits::Unit.new(2, ["<meter>", "<meter>"], ["<second>"])
      expect(unit.units).to eq("m^2/s")
    end

    it "converts array denominator to string" do
      unit = RubyUnits::Unit.new(2, ["<meter>"], ["<second>", "<second>"])
      expect(unit.units).to eq("m/s^2")
    end

    it "handles both numerator and denominator as arrays" do
      unit = RubyUnits::Unit.new(1, ["<kilogram>", "<meter>"], ["<second>", "<second>"])
      expect(unit.units).to eq("kg*m/s^2")
    end
  end

  describe "caching behavior" do
    before do
      # Clear cache before each test
      RubyUnits::Unit.clear_cache
    end

    it "caches regular unit strings" do
      RubyUnits::Unit.new("1 m")
      expect(RubyUnits::Unit.cached.keys).to include("m")
    end

    it "does not cache temperature units" do
      RubyUnits::Unit.new("100 tempK")
      expect(RubyUnits::Unit.cached.keys.any? { |k| k =~ /temp/ }).to be false
    end

    it "does not cache special format units" do
      RubyUnits::Unit.new("5%")
      expect(RubyUnits::Unit.cached.keys).not_to include("%")
    end

    it "caches unary units when scalar is 1" do
      unit = RubyUnits::Unit.new("1 m/s")
      expect(RubyUnits::Unit.cached.get("m/s")).to eq(unit)
    end

    it "caches unit definition when scalar is not 1" do
      RubyUnits::Unit.new("5 m/s")
      cached = RubyUnits::Unit.cached.get("m/s")
      expect(cached).not_to be_nil
      expect(cached.scalar).to eq(1)
    end
  end

  describe "avoiding unnecessary cache values" do
    around do |example|
      caches = [RubyUnits::Unit.cached, RubyUnits::Unit.base_unit_cache]
      previous = caches.map { |cache| cache.data.dup }
      caches.each(&:clear)
      example.run
    ensure
      caches.zip(previous).each { |cache, data| cache.data.replace(data) }
    end

    it "does not reconstruct cached aliases or canonical units" do
      RubyUnits::Unit.new("1 meter")
      allow(RubyUnits::Unit).to receive(:new).and_call_original

      expect(RubyUnits::Unit.new("5 meter")).to have_attributes(scalar: 5, units: "m")
      expect(RubyUnits::Unit).not_to have_received(:new).with("meter")
      expect(RubyUnits::Unit).not_to have_received(:new).with("m")
    end

    it "does not construct a value for an excluded special-format key" do
      allow(RubyUnits::Unit).to receive(:new).and_call_original

      expect(RubyUnits::Unit.new("5%").scalar).to eq(5)
      expect(RubyUnits::Unit.cached.get("%")).to be_nil
      expect(RubyUnits::Unit).not_to have_received(:new).with("%")
    end
  end

  describe "edge cases in initialization" do
    it "does not expose mutable tokens from parsed units or share them with the registry" do
      original = RubyUnits::Unit.new("2 m/s")
      expect { original.numerator.first.replace("<second>") }.to raise_error(FrozenError)
      expect { original.denominator.first.replace("<meter>") }.to raise_error(FrozenError)
      expect(original.numerator.first).not_to equal(RubyUnits::Unit.unit_map.fetch("m"))
      expect(original.denominator.first).not_to equal(RubyUnits::Unit.unit_map.fetch("s"))
    end

    it "does not expose mutable tokens from a copied unit" do
      original = RubyUnits::Unit.new("2 m/s")
      copy = RubyUnits::Unit.new(original)
      expect { copy.numerator.first.replace("<second>") }.to raise_error(FrozenError)
      expect { copy.denominator.first.replace("<meter>") }.to raise_error(FrozenError)
      expect(original.units).to eq("m/s")
    end

    it "handles nested array initialization" do
      inner_array = [5, "m"]
      unit = RubyUnits::Unit.new(inner_array)
      expect(unit.scalar).to eq(5)
      expect(unit.units).to eq("m")
    end

    it "handles Unit copy through single argument" do
      original = RubyUnits::Unit.new("10 kg")
      copy = RubyUnits::Unit.new(original)
      expect(copy.scalar).to eq(10)
      expect(copy.units).to eq("kg")
      expect(copy).not_to be(original) # Different object
    end

    it "freezes instance variables after initialization" do
      unit = RubyUnits::Unit.new("5 m")
      expect(unit.scalar).to be_frozen
      expect(unit.numerator).to be_frozen
      expect(unit.denominator).to be_frozen
      expect(unit.base_scalar).to be_frozen
    end
  end

  describe "two-argument initialization with caching" do
    before do
      RubyUnits::Unit.clear_cache
    end

    it "uses cached unit when available" do
      # Prime the cache
      RubyUnits::Unit.new("m")

      # This should use the cached version
      unit = RubyUnits::Unit.new(5, "m")
      expect(unit.scalar).to eq(5)
      expect(unit.units).to eq("m")
    end

    it "parses when unit not in cache" do
      # Clear cache to ensure it's not cached
      RubyUnits::Unit.clear_cache

      unit = RubyUnits::Unit.new(3, "kg*m/s^2")
      expect(unit.scalar).to eq(3)
      expect(unit.units).to eq("kg*m/s^2")
    end
  end

  describe "three-argument initialization with caching" do
    before do
      RubyUnits::Unit.clear_cache
    end

    it "uses cached unit when available" do
      # Prime the cache
      RubyUnits::Unit.new("m/s")

      # This should use the cached version
      unit = RubyUnits::Unit.new(10, "m", "s")
      expect(unit.scalar).to eq(10)
      expect(unit.units).to eq("m/s")
    end

    it "parses when unit not in cache" do
      RubyUnits::Unit.clear_cache

      unit = RubyUnits::Unit.new(2, "m^2", "s^2")
      expect(unit.scalar).to eq(2)
      expect(unit.units).to eq("m^2/s^2")
    end
  end
end
