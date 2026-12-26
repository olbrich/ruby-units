# frozen_string_literal: true

require_relative "../spec_helper"

describe "astronomical units" do
  it "defines a light-year with the Julian year of 365.25 days" do
    expect(RubyUnits::Unit.new("1 ly").convert_to("m").scalar).to eq(9_460_730_472_580_800)
  end

  it "defines a parsec as the distance at which one AU subtends one arcsecond" do
    expect(RubyUnits::Unit.new("1 pc").convert_to("AU").scalar).to be_within(1e-6).of(648_000 / Math::PI)
  end

  it "converts between parsecs and light-years" do
    expect(RubyUnits::Unit.new("1 pc").convert_to("ly").scalar).to be_within(1e-9).of(3.261563777)
  end
end
