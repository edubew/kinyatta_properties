require "test_helper"

class PropertyTest < ActiveSupport::TestCase
  test "land needs a size and a unit" do
    property = Property.new(title: "Plot", kind: "land", location: "Somewhere")

    assert_not property.valid?
    assert_includes property.errors.attribute_names, :land_size
    assert_includes property.errors.attribute_names, :land_size_unit
  end

  test "switching a home to land clears the home fields" do
    property = properties(:sample_house)
    property.update!(kind: "land", land_size: 1, land_size_unit: "acres")

    assert_nil property.bedrooms
  end

  test "an unknown kind is invalid instead of crashing" do
    property = Property.new(title: "Test", kind: "castle", location: "Test")

    assert_not property.valid?
  end

  test "needs an agent" do
    property = Property.new(title: "SAMPLE", kind: "house", location: "Sample location")

    assert_not property.valid?
    assert_includes property.errors.attribute_names, :agent
  end

  test "agents see only their own listings and the owner sees all" do
    assert_equal [ properties(:sample_house) ], Property.visible_to(users(:agent)).to_a
    assert_equal Property.count, Property.visible_to(users(:owner)).count
  end

  test "recognises houses and apartments as homes" do
    assert_predicate properties(:sample_house), :home?

    apartment = Property.new(kind: "apartment")
    assert_predicate apartment, :home?

    refute_predicate properties(:sample_land), :home?
  end
end
