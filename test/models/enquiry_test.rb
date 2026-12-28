require "test_helper"

class EnquiryTest < ActiveSupport::TestCase
  test "cleans up the phone number" do
    enquiry = properties(:sample_house).enquiries.new(name: "Test", phone: "0712345678")

    assert_equal "0712345678", enquiry.phone
  end

  test "rejects a phone number that is too short" do
    enquiry = properties(:sample_house).enquiries.new(name: "Test", phone: "07123456")

    assert_not enquiry.valid?
  end

  test "starts as pending" do
    assert_equal "pending", Enquiry.new.status
  end

  test "agents see only enquiries on their own listings and the owner sees all" do
    assert_equal [ enquiries(:sample_enquiry) ], Enquiry.visible_to(users(:agent)).to_a
    assert_equal Enquiry.count, Enquiry.visible_to(users(:owner)).count
  end

  test "the brief is optional" do
    enquiry = Enquiry.new(name: "Test", phone: "0712345678")

    assert_predicate enquiry, :valid?
    assert_empty enquiry.brief_details
  end

  test "keeps a full brief and describes it in words" do
    enquiry = Enquiry.new(
      name: "Test", phone: "0712345678", interest: "buy", property_kind: "apartment",
      areas: "Kilimani, Lavington", budget: "up_to_25m", min_bedrooms: 2, timeline: "three_months"
    )

    assert_predicate enquiry, :valid?
    assert_equal [
      [ "Looking to", "Buying a property" ],
      [ "Property type", "Apartment" ],
      [ "Areas", "Kilimani, Lavington" ],
      [ "Budget", "Up to KES 25M" ],
      [ "Bedrooms", "2+" ],
      [ "Timeline", "Within 3 months" ]
    ], enquiry.brief_details
  end

  test "rejects brief values that are not on the form" do
    %i[interest property_kind budget timeline].each do |field|
      enquiry = Enquiry.new(name: "Test", phone: "0712345678", field => "nonsense")

      assert_not enquiry.valid?, "#{field} should be restricted to the listed choices"
      assert_includes enquiry.errors.attribute_names, field
    end

    [ 0, 11 ].each do |bedrooms|
      enquiry = Enquiry.new(name: "Test", phone: "0712345678", min_bedrooms: bedrooms)

      assert_not enquiry.valid?
      assert_includes enquiry.errors.attribute_names, :min_bedrooms
    end
  end

  test "blank brief answers are stored as nothing" do
    enquiry = Enquiry.new(name: "Test", phone: "0712345678", interest: "", budget: "", areas: "   ")

    assert_nil enquiry.interest
    assert_nil enquiry.budget
    assert_nil enquiry.areas
  end

  test "someone selling or asking for a valuation keeps no buyer-only fields" do
    enquiry = Enquiry.new(
      name: "Test", phone: "0712345678", interest: "sell",
      areas: "Karen", budget: "up_to_25m", min_bedrooms: 3
    )
    enquiry.valid?

    assert_nil enquiry.budget
    assert_nil enquiry.min_bedrooms
    assert_equal "Karen", enquiry.areas
  end

  test "the property types match the ones listings use" do
    assert_equal Property.kinds.keys.sort, Enquiry::PROPERTY_KINDS.keys.sort
  end

  test "turns the filters of an empty search into the start of a brief" do
    brief = Enquiry.brief_from_search(
      "purpose" => "rent", "kind" => "apartment", "location" => " Kilimani ", "max_price" => "25000000", "beds" => "2"
    )

    assert_equal(
      { interest: "rent", property_kind: "apartment", areas: "Kilimani", budget: "up_to_25m", min_bedrooms: 2 },
      brief
    )
  end

  test "ignores search filters it does not recognise" do
    assert_equal({}, Enquiry.brief_from_search({}))
    assert_equal({}, Enquiry.brief_from_search("location" => "", "kind" => ""))
    assert_equal(
      { interest: "buy" },
      Enquiry.brief_from_search("kind" => "castle", "max_price" => "7", "beds" => "99", "other" => "x")
    )
  end

  test "people selling or asking for a valuation are suggested as sellers" do
    assert_equal "seller", Enquiry.new(interest: "sell").suggested_contact_type
    assert_equal "seller", Enquiry.new(interest: "valuation").suggested_contact_type
  end

  test "everyone else is suggested as a buyer" do
    %w[buy rent other].each do |interest|
      assert_equal "buyer", Enquiry.new(interest: interest).suggested_contact_type
    end

    assert_equal "buyer", Enquiry.new.suggested_contact_type
  end
end
