require "test_helper"

class EnquiriesControllerTest < ActionDispatch::IntegrationTest
  test "a visitor can send an enquiry about a published listing" do
    property = properties(:sample_house)

    assert_difference("property.enquiries.count", 1) do
      post property_enquiries_url(property), params: { enquiry: { name: "SAMPLE Buyer", phone: "0712345678" } }
    end

    assert_redirected_to property_url(property)
  end

  test "draft listings cannot receive enquiries" do
    post property_enquiries_url(properties(:sample_land)),
         params: { enquiry: { name: "SAMPLE Buyer", phone: "0712345678" } }

         assert_response :not_found
  end
end
