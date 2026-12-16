require "test_helper"

class Admin::EnquiriesControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:owner) }

  test "lists enquiries" do
    get admin_enquiries_url

    assert_response :success
    assert_select "td", /SAMPLE Buyer/
  end

  test "updates the status" do
    enquiry = enquiries(:sample_enquiry)

    patch admin_enquiry_url(enquiry), params: { enquiry: { status: "contacted" } }

    assert_equal "contacted", enquiry.reload.status
  end

  test "filters enquiries by status" do
    sign_in_as users(:owner)

    get admin_enquiries_url, params: { status: "pending" }

    assert_response :success
    assert_select "a[href=?]", admin_enquiry_path(enquiries(:sample_enquiry))
    assert_select "a[href=?]", admin_enquiry_path(enquiries(:sample_land_enquiry))
  end

  test "searches enquiries by customer name" do
    sign_in_as users(:owner)

    get admin_enquiries_url, params: { q: "SAMPLE Buyer" }

    assert_response :success
    assert_select "a[href=?]", admin_enquiry_path(enquiries(:sample_enquiry))
    assert_select "a[href=?]", admin_enquiry_path(enquiries(:sample_land_enquiry)), count: 0
  end

  test "ignores an invalid enquiry status filter" do
    sign_in_as users(:owner)

    get admin_enquiries_url, params: { status: "unknown" }

    assert_response :success
    assert_select "a[href=?]", admin_enquiry_path(enquiries(:sample_enquiry))
    assert_select "a[href=?]", admin_enquiry_path(enquiries(:sample_land_enquiry))
  end
end
