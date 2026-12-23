# frozen_string_literal: true

RSpec.describe "Subclass" do
  subject(:subclass) { Class.new(RubyUnits::Unit) }

  it "can be subclassed" do
    expect(subclass).to be < RubyUnits::Unit
  end

  it "can be instantiated" do
    expect(subclass.new("1 m")).to be_a(RubyUnits::Unit)
  end

  it "compares to the parent class" do
    expect(subclass.new("1 m")).to eq(RubyUnits::Unit.new("1 m"))
  end

  it "uses equivalent parent and subclass quantities as the same hash key" do
    parent = RubyUnits::Unit.new("1 m")
    child = subclass.new("100 cm")

    expect({ parent => :length }[child]).to eq(:length)
    expect({ child => :length }[parent]).to eq(:length)
  end

  it "preserves correct signatures and kinds in subclass arithmetic" do
    speed = subclass.new("6 m") / subclass.new("2 s")

    expect(speed).to be_an_instance_of(subclass)
    expect(speed).to be_compatible_with(RubyUnits::Unit.new("1 m/s"))
    expect(speed.kind).to eq(:speed)
  end

  it "can be added to another subclass instance" do
    expect(subclass.new("1 m") + subclass.new("1 m")).to eq(RubyUnits::Unit.new("2 m"))
  end

  it "returns a subclass object when added to another instance of a subclass" do
    expect(subclass.new("1 m") + subclass.new("1 m")).to be_an_instance_of(subclass)
  end

  it "returns an instance of the parent class when added to another instance of a subclass" do
    expect(RubyUnits::Unit.new("1 m") + subclass.new("1 m")).to be_an_instance_of(RubyUnits::Unit)
  end

  it "returns an instance of the subclass when added to an instance of the parent class" do
    expect(subclass.new("1 m") + RubyUnits::Unit.new("1 m")).to be_an_instance_of(subclass)
  end
end
