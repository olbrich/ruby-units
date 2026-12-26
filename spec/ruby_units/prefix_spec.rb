# frozen_string_literal: true

require_relative "../spec_helper"

describe "prefixes" do
  describe "SI prefixes added in 2022" do
    {
      "ronna" => ["R", 10**27],
      "quetta" => ["Q", 10**30],
      "ronto" => ["r", Rational(1, 10**27)],
      "quecto" => ["q", Rational(1, 10**30)]
    }.each do |name, (symbol, factor)|
      it "supports #{name} and its symbol #{symbol}" do
        expect(RubyUnits::Unit.new("1 #{name}meter")).to eq(RubyUnits::Unit.new("1 #{symbol}m"))
        expect(RubyUnits::Unit.new("1 #{symbol}m").convert_to("m").scalar).to be_within(factor * 1e-12).of(factor)
      end
    end

    it "does not change units that start with the same letters" do
      expect(RubyUnits::Unit.new("1 rd")).to eq(RubyUnits::Unit.new("1 rod"))
      expect(RubyUnits::Unit.new("1 qt")).to eq(RubyUnits::Unit.new("1 quart"))
    end
  end

  describe "binary prefixes added in 2025" do
    { "robi" => ["Ri", 2**90], "quebi" => ["Qi", 2**100] }.each do |name, (symbol, factor)|
      it "supports #{name} and its symbol #{symbol}" do
        expect(RubyUnits::Unit.new("1 #{name}byte")).to eq(RubyUnits::Unit.new("1 #{symbol}B"))
        expect(RubyUnits::Unit.new("1 #{symbol}B").convert_to("B").scalar).to eq(factor)
      end
    end
  end

  describe "SI prefixes below 1" do
    { "d" => 1, "c" => 2, "m" => 3, "u" => 6, "n" => 9, "p" => 12, "f" => 15, "a" => 18, "z" => 21, "y" => 24, "r" => 27, "q" => 30 }.each do |symbol, exponent|
      it "defines #{symbol} as exactly 10**-#{exponent}" do
        expect(RubyUnits::Unit.new("1 #{symbol}m").convert_to("m").scalar).to eq(Rational(1, 10**exponent))
      end
    end
  end
end
