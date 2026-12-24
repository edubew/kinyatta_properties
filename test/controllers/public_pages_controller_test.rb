require "test_helper"

class PublicPagesControllerTest < ActionDispatch::IntegrationTest
  test "shows the about page" do
    get about_url

    assert_response :success
    assert_select "h1", "Property decisions become easier with clear guidance."
    assert_select ".leuk-about-header"
    assert_select "img", count: 0
  end

  test "shows the contact page" do
    get contact_url

    assert_response :success
    assert_select "form.public-contact-form"
  end

  test "shows the frequently asked questions page" do
    get faqs_url

    assert_response :success
    assert_select "h1", "Property questions, answered clearly."
    assert_select "details", minimum: 3
  end

  test "the contact form asks for an optional brief and does not require a message" do
    get contact_url

    assert_response :success
    assert_select "select[name='enquiry[interest]'] option[selected][value='buy']"
    assert_select "select[name='enquiry[property_kind]']"
    assert_select "input[name='enquiry[areas]']"
    assert_select "select[name='enquiry[budget]']"
    assert_select "select[name='enquiry[min_bedrooms]']"
    assert_select "select[name='enquiry[timeline]']"
    assert_select "textarea[name='enquiry[message]'][required]", count: 0
  end

  test "the contact form starts from the filters of a search that found nothing" do
    get contact_url, params: {
      purpose: "rent", kind: "apartment", location: "Kilimani", max_price: "25000000", beds: "2"
    }

    assert_select "select[name='enquiry[interest]'] option[selected][value='rent']"
    assert_select "select[name='enquiry[property_kind]'] option[selected][value='apartment']"
    assert_select "input[name='enquiry[areas]'][value=?]", "Kilimani"
    assert_select "select[name='enquiry[budget]'] option[selected][value='up_to_25m']"
    assert_select "select[name='enquiry[min_bedrooms]'] option[selected][value='2']"
  end
end
