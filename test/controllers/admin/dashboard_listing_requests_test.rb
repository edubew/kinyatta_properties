require "test_helper"

class Admin::DashboardListingRequestsTest < ActionDispatch::IntegrationTest
  test "owner sees assigned and unassigned listing requests on the dashboard" do
    assigned_request = create_listing_request(assigned_agent: users(:agent))
    unassigned_request = create_listing_request(name: "Brian Owner", phone: "0712345679")

    sign_in_as users(:owner)
    get admin_root_path

    assert_response :success
    assert_select ".dashboard-request__reference", text: assigned_request.reference
    assert_select ".dashboard-request__reference", text: unassigned_request.reference
    assert_select ".dashboard-request-stat .stat__value", text: "2"
  end

  test "agent sees only listing requests assigned to them on the dashboard" do
    assigned_request = create_listing_request(assigned_agent: users(:agent))
    unassigned_request = create_listing_request(name: "Brian Owner", phone: "0712345679")

    sign_in_as users(:agent)
    get admin_root_path

    assert_response :success
    assert_select ".dashboard-request__reference", text: assigned_request.reference
    assert_select ".dashboard-request__reference", text: unassigned_request.reference, count: 0
    assert_select ".dashboard-request-stat .stat__value", text: "1"
  end

  private

  def create_listing_request(attributes = {})
    ListingRequest.create!({
      name: "Amina Owner",
      phone: "0712 345 678",
      email: "amina@example.com",
      kind: "house",
      purpose: "sale",
      location: "Karen, Nairobi",
      price: 45_000_000,
      details: "A family home available for sale."
    }.merge(attributes))
  end
end
