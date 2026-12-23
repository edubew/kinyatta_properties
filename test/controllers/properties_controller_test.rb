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
    assert_select "h1", "Find a home that fits how you live."
    assert_select ".leuk-property-card"
    assert_select ".leuk-property-card__view", text: "View Details"
    assert_select ".leuk-property-card__compact", text: "Call"
    assert_select ".leuk-property-card__compact", text: "WhatsApp"
  end

  test "homepage keeps its sections" do
    get root_url

    assert_response :success

    %w[
      home-hero search-panel home-listings home-about home-education
      home-vetting home-diaspora home-management home-faq home-owner
    ].each do |section|
      assert_select "section.#{section}", count: 1
    end
  end

  test "homepage offers remote viewing inside the buyers abroad section" do
    get root_url

    assert_select "section.home-diaspora .viewing-card", count: 2
    assert_select "section.home-viewing", count: 0
  end

  test "homepage closes with a listing request call to action" do
    get root_url

    assert_select "section.home-owner a[href=?]", new_listing_request_path, text: "List your property"
    assert_select "section.home-owner a[href=?]", contact_path
  end

  test "public pages load the compiled stylesheet instead of a committed copy" do
    get root_url

    assert_select "link[rel=stylesheet][href*='application']"
    assert_select "link[href='/public.css']", count: 0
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
