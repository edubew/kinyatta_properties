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
      home-vetting home-diaspora home-management home-faq home-cta
    ].each do |section|
      assert_select "section.#{section}", count: 1
    end
  end

  test "homepage offers remote viewing inside the buyers abroad section" do
    get root_url

    assert_select "section.home-diaspora .viewing-card", count: 2
    assert_select "section.home-viewing", count: 0
  end

  test "homepage headline emphasises a single phrase" do
    get root_url

    assert_select "h1 .home-hero__accent", count: 1, text: "how you live."
  end

  test "homepage closes with a buyer call to action and a quieter owner link" do
    get root_url

    assert_select "section.home-cta h2", "Let's find the right property for you."
    assert_select "section.home-cta a[href=?]", contact_path, text: "Talk to an advisor"
    assert_select "section.home-cta a[href=?]", properties_path, text: "Browse properties"
    assert_select "section.home-cta .home-cta__owner a[href=?]", new_listing_request_path, text: "List your property"
  end

  test "education section links on to more educational content" do
    get root_url

    assert_select "section.home-education a[href=?]", faqs_path, text: "View more educational content"
  end

  test "each education card plays its own video" do
    get root_url

    sources = css_select("section.home-education video").map { |video| video["src"] }

    assert_equal 3, sources.size
    assert_equal 3, sources.uniq.size
  end

  test "the remote walkthrough tile is a real video player and the 360 tile is not" do
    get root_url

    assert_select "section.home-diaspora video", count: 1
    assert_select "section.home-diaspora .viewing-card--video video[controls]", count: 1
  end

  test "the FAQ feature video points at a real file" do
    get root_url

    source = css_select("section.home-faq video").first["src"]

    assert_equal "/videos/video4.mp4", source.delete_suffix("#t=0.1")
    assert File.file?(Rails.root.join("public#{source.delete_suffix("#t=0.1")}"))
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

  test "a listing page says plainly what has not been checked" do
    get property_url(properties(:sample_house))

    assert_response :success
    assert_select "section.checks h2", "What we have checked"
    assert_select ".checks__item", count: 4
    assert_select ".checks__item--done", count: 0
    assert_select ".checks__status", text: /Not yet checked/, count: 4
  end

  test "a listing page shows the date of each completed check" do
    property = properties(:sample_house)
    property.update!(title_searched_on: Date.new(2026, 11, 20))

    get property_url(property)

    assert_select ".checks__item--done", count: 1
    assert_select ".checks__item--done time[datetime=?]", "2026-11-20", text: "20 November 2026"
    assert_select ".checks__status", text: /Not yet checked/, count: 3
  end

  test "an empty search points the visitor at the brief form with their filters" do
    get properties_url, params: { purpose: "sale", kind: "land", location: "Karen", beds: "" }

    assert_response :success
    assert_select ".empty-state h3", "No published properties match this search."
    assert_select ".empty-state a[href=?]", contact_path(purpose: "sale", kind: "land", location: "Karen"),
      text: "Send us your brief"
    assert_select ".empty-state a[href=?]", properties_path, text: "Clear filters"
  end

  test "an empty catalogue still offers the brief form" do
    Property.update_all(status: "draft")

    get properties_url

    assert_response :success
    assert_select ".empty-state h3", "No properties are published right now."
    assert_select ".empty-state a[href=?]", contact_path, text: "Send us your brief"
    assert_select ".empty-state a", text: "Clear filters", count: 0
  end
end
