require "test_helper"

class PropertyAssistantControllerTest < ActionDispatch::IntegrationTest
  test "searches published properties and excludes drafts" do
    get property_assistant_search_url,
      params: { purpose: "sale", kind: "house", location: "Sample", beds: "3" },
      as: :json

    assert_response :success
    body = JSON.parse(response.body)
    assert_equal 1, body["properties"].length
    assert_equal "SAMPLE 3-bedroom house", body["properties"].first["title"]
  end

  test "returns no properties for unmatched search" do
    get property_assistant_search_url,
      params: { location: "A location that does not exist" },
      as: :json

    assert_response :success
    assert_empty JSON.parse(response.body)["properties"]
  end

  test "submits a viewing request to the existing enquiry workflow" do
    property = properties(:sample_house)

    assert_difference("property.enquiries.count", 1) do
      post property_assistant_submit_url,
        params: {
          flow: "viewing",
          property_id: property.id,
          name: "Amina Buyer",
          phone: "0712345678",
          email: "amina@example.com",
          preferred_date: "2026-12-20",
          preferred_time: "10:30",
          message: "Please arrange a morning viewing."
        },
        as: :json
    end

    assert_response :success
    enquiry = property.enquiries.order(:id).last
    assert_includes enquiry.message, "Preferred date: 2026-12-20"
    assert_includes enquiry.message, "Preferred time: 10:30"
  end

  test "submits a general question as an enquiry without a property" do
    assert_difference("Enquiry.count", 1) do
      post property_assistant_submit_url,
        params: {
          flow: "question",
          name: "Amina Buyer",
          phone: "0712345678",
          email: "amina@example.com",
          message: "Do you have properties outside Nairobi?"
        },
        as: :json
    end

    assert_response :success
    assert_nil Enquiry.order(:id).last.property
  end

  test "provides active agent phone and WhatsApp links" do
    get property_assistant_agents_url, as: :json

    assert_response :success
    agents = JSON.parse(response.body)["agents"]
    assert agents.any?
    assert agents.all? { |agent| agent["tel_url"].start_with?("tel:+254") }
    assert agents.all? { |agent| agent["whatsapp_url"].start_with?("https://wa.me/254") }
  end
end
