require "test_helper"

class ListingRequestTest < ActiveSupport::TestCase
  def build_listing_request(attributes = {})
    ListingRequest.new({
      name: "SAMPLE Property Owner",
      phone: "0712 345 678",
      email: "OWNER@EXAMPLE.COM",
      kind: "house",
      purpose: "sale",
      location: "Karen, Nairobi",
      price: 45_000_000,
      details: "SAMPLE: Three-bedroom house."
    }.merge(attributes))
  end

  test "valid listing request" do
    request = build_listing_request

    assert_predicate request, :valid?
    assert_equal "0712345678", request.phone
    assert_equal "owner@example.com", request.email
    assert request.pending?
    assert request.sale?
  end

  test "requires the owner's name, phone, property type, purpose and location" do
    request = build_listing_request(
      name: "",
      phone: "",
      kind: nil,
      purpose: nil,
      location: ""
    )

    assert_not request.valid?

    assert_includes request.errors[:name], "can't be blank"
    assert_includes request.errors[:phone], "can't be blank"
    assert_includes request.errors[:kind], "can't be blank"
    assert_includes request.errors[:purpose], "can't be blank"
    assert_includes request.errors[:location], "can't be blank"
  end

  test "rejects an invalid phone number" do
    request = build_listing_request(phone: "123")

    assert_not request.valid?
    assert_includes request.errors[:phone],
      "should be a valid phone number"
  end

  test "price is optional but cannot be negative" do
    assert_predicate build_listing_request(price: nil), :valid?

    request = build_listing_request(price: -1)

    assert_not request.valid?
    assert request.errors[:price].any?
  end

  test "normalizes email addresses" do
    request = build_listing_request(email: "  OWNER@EXAMPLE.COM  ")

    assert_equal "owner@example.com", request.email
  end

  test "generates a reference after saving" do
    request = build_listing_request
    request.save!

    assert_match(/\ALR-\d{5}\z/, request.reference)
  end

  test "agents only see requests assigned to them" do
    assigned = ListingRequest.create!(
      build_listing_request.attributes.except(
        "id", "created_at", "updated_at"
      ).merge(assigned_agent: users(:agent))
    )

    unassigned = ListingRequest.create!(
      name: "SAMPLE Unassigned Owner",
      phone: "0722345000",
      kind: "land",
      purpose: "sale",
      location: "Kitengela"
    )

    assert_equal [ assigned ],
      ListingRequest.visible_to(users(:agent)).to_a

    assert_includes ListingRequest.visible_to(users(:owner)), assigned
    assert_includes ListingRequest.visible_to(users(:owner)), unassigned
  end

  test "cannot assign a request to the owner account" do
    request = build_listing_request(assigned_agent: users(:owner))

    assert_not request.valid?
    assert_includes request.errors[:assigned_agent],
      "must be an active agent"
  end

  test "a request cannot be marked as listed without a property" do
    request = build_listing_request(status: "listed")

    assert_not request.valid?
    assert_includes request.errors[:property],
      "must be linked before a request can be marked as listed"
  end

  test "a request can be marked as listed when linked to a property" do
    request = build_listing_request(
      status: "listed",
      property: properties(:sample_house)
    )

    assert_predicate request, :valid?
  end
end
