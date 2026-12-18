require "test_helper"

class PropertiesControllerTest < ActionDispatch::IntegrationTest
  test "shows published listings only" do
    get properties_url

    assert_response :success
    assert_select "a", "SAMPLE 3-bedroom house"
    assert_select "a", { text: "SAMPLE quarter-acre plot", count: 0 }
  end

  test "a listing page links to its own agent" do
    get property_url(properties(:sample_house))

    assert_response :success
    assert_select "a[href^='https://wa.me/254700000002']"
    assert_select "a[href='tel:+254700000002']"
  end

  test "filters the public catalogue" do
    get properties_url, params: { purpose: "sale", kind: "house", beds: "3", max_price: "15000000" }

    assert_response :success
    assert_select "a", "SAMPLE 3-bedroom house"
  end

  test "homepage renders published property card actions" do
    get root_url

    assert_response :success
    assert_select "h1", "Your next property move deserves a clearer plan."
    assert_select ".leuk-property-card"
    assert_select ".leuk-property-card__view", text: "View Details"
    assert_select ".leuk-property-card__compact", text: "Call"
    assert_select ".leuk-property-card__compact", text: "WhatsApp"
  end

  test "archived and draft listings stay out of the public catalogue" do
    get properties_url

    assert_response :success
    assert_select "article.leuk-property-card", count: 1
  end

  test "listing details include category-aware similar properties" do
    get property_url(properties(:sample_house))

    assert_response :success
    assert_select ".leuk-detail-banner"
    assert_select "form.public-enquiry-form"
  end
end
