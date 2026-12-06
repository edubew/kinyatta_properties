require "test_helper"

class Admin::EnquiryScopingTest < ActionDispatch::IntegrationTest
  setup do
    @on_house = enquiries(:sample_enquiry)       # on the agent's listing
    @on_land = enquiries(:sample_land_enquiry)   # on the owner's listing
  end

  test "an agent's enquiries page shows only enquiries on their own listings" do
    sign_in_as users(:agent)

    get admin_enquiries_url

    assert_response :success
    assert_select "a[href=?]", admin_enquiry_path(@on_house)
    assert_select "a[href=?]", admin_enquiry_path(@on_land), count: 0
  end

  test "the owner's enquiries page shows every enquiry" do
    sign_in_as users(:owner)

    get admin_enquiries_url

    assert_response :success
    assert_select "a[href=?]", admin_enquiry_path(@on_house)
    assert_select "a[href=?]", admin_enquiry_path(@on_land)
  end

  test "an agent can open an enquiry on their listing and change its status" do
    sign_in_as users(:agent)

    get admin_enquiry_url(@on_house)
    assert_response :success

    patch admin_enquiry_url(@on_house), params: { enquiry: { status: "contacted" } }
    assert_redirected_to admin_enquiry_url(@on_house)
    assert_equal "contacted", @on_house.reload.status
  end

  test "an enquiry on someone else's listing looks like it does not exist" do
    sign_in_as users(:agent)

    get admin_enquiry_url(@on_land)

    assert_response :not_found
  end

  test "an agent cannot change the status of someone else's enquiry" do
    sign_in_as users(:agent)

    patch admin_enquiry_url(@on_land), params: { enquiry: { status: "closed" } }

    assert_response :not_found
    assert_equal "pending", @on_land.reload.status
  end

  test "the owner can open an enquiry on an agent's listing" do
    sign_in_as users(:owner)

    get admin_enquiry_url(@on_house)

    assert_response :success
  end
end
