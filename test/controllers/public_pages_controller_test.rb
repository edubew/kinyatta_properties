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
end
