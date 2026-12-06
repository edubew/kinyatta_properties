require "test_helper"

class Admin::DashboardScopingTest < ActionDispatch::IntegrationTest
  setup do
    @on_house = enquiries(:sample_enquiry)
    @on_land = enquiries(:sample_land_enquiry)
  end

  test "an agent's overview counts and lists only their own work" do
    agent = users(:agent)
    sign_in_as agent

    get admin_root_url

    assert_response :success
    assert_select ".stat:nth-child(1) .stat__value", text: Property.visible_to(agent).published.count.to_s
    assert_select ".stat:nth-child(2) .stat__value", text: Property.visible_to(agent).draft.count.to_s
    assert_select ".stat:nth-child(3) .stat__value", text: "1"
    assert_select "a[href=?]", admin_enquiry_path(@on_house)
    assert_select "a[href=?]", admin_enquiry_path(@on_land), count: 0
  end

  test "the owner's overview counts and lists everything" do
    sign_in_as users(:owner)

    get admin_root_url

    assert_response :success
    assert_select ".stat:nth-child(3) .stat__value", text: "2"
    assert_select "a[href=?]", admin_enquiry_path(@on_house)
    assert_select "a[href=?]", admin_enquiry_path(@on_land)
  end

  test "the overview shows the latest enquiries heading" do
    sign_in_as users(:owner)

    get admin_root_url

    assert_select "h2", text: "Latest enquiries"
  end
end
