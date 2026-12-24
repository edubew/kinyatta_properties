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

  test "a visitor can send a general enquiry without a property" do
    assert_difference("Enquiry.count", 1) do
      post general_enquiries_url, params: {
        enquiry: {
          name: "SAMPLE General Enquirer",
          phone: "0712345678",
          email: "general@example.com",
          message: "Do you cover Kilimani?"
        }
      }
    end

    assert_redirected_to contact_url
    assert_nil Enquiry.order(:id).last.property
  end

  test "a general enquiry keeps the brief that came with it" do
    assert_difference("Enquiry.count", 1) do
      post general_enquiries_url, params: {
        enquiry: {
          name: "SAMPLE Brief Buyer", phone: "0712345678",
          interest: "buy", property_kind: "apartment", areas: "Kilimani",
          budget: "up_to_50m", min_bedrooms: "2", timeline: "three_months"
        }
      }
    end

    enquiry = Enquiry.order(:id).last
    assert_equal "buy", enquiry.interest
    assert_equal "apartment", enquiry.property_kind
    assert_equal "Kilimani", enquiry.areas
    assert_equal "up_to_50m", enquiry.budget
    assert_equal 2, enquiry.min_bedrooms
    assert_equal "three_months", enquiry.timeline
  end

  test "a general enquiry needs only a name and a phone number" do
    assert_difference("Enquiry.count", 1) do
      post general_enquiries_url, params: { enquiry: { name: "SAMPLE Quick Enquirer", phone: "0712345678" } }
    end

    assert_redirected_to contact_url
  end

  test "an invalid general enquiry shows the form again with what was typed" do
    assert_no_difference("Enquiry.count") do
      post general_enquiries_url, params: {
        enquiry: { name: "SAMPLE Brief Buyer", phone: "123", interest: "rent", areas: "Karen" }
      }
    end

    assert_response :unprocessable_content
    assert_select ".listing-request-errors li", text: /Phone/
    assert_select "input[name='enquiry[areas]'][value=?]", "Karen"
    assert_select "select[name='enquiry[interest]'] option[selected][value=?]", "rent"
  end

  test "an invalid listing enquiry shows the form errors instead of failing" do
    assert_no_difference("Enquiry.count") do
      post property_enquiries_url(properties(:sample_house)),
        params: { enquiry: { name: "SAMPLE Buyer", phone: "123" } }
    end

    assert_response :unprocessable_content
    assert_select ".listing-request-errors li", text: /Phone/
  end
end
