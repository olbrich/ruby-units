# frozen_string_literal: true

require_relative "../spec_helper"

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
