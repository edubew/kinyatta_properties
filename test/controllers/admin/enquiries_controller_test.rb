require "test_helper"

class Admin::EnquiriesControllerTest < ActionDispatch::IntegrationTest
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
end
