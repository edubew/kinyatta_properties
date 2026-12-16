require "test_helper"

class Admin::DashboardControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:owner) }
  test "should get show" do
    get admin_root_url
    assert_response :success
  end

  test "shows enquiry pipeline and property inventory" do
    get admin_root_url
    assert_response :success

    assert_select "h2", text: "Enquiry pipeline"
    assert_select "h2", text: "Published inventory"

    assert_select ".pipeline-row", count: 3
    assert_select ".inventory-row", count: 3
    assert_select ".dashboard-listing"
  end

  test "shows five summary cards and keeps listing requests outside the inventory grid" do
    get admin_root_url

    assert_response :success
    assert_select ".stats > .stat", count: 5
    assert_select ".stats > a.dashboard-request-stat", count: 1
    assert_select ".dashboard-requests-panel", count: 1
    assert_select ".dashboard-grid--secondary > .dashboard-requests-panel", count: 0
  end
end
