require "test_helper"

class PublicPagesControllerTest < ActionDispatch::IntegrationTest
  test "shows the about page" do
    get about_url

    assert_response :success
    assert_select "h1", "Property is personal. Our service is too."
  end

  test "shows the contact page" do
    get contact_url

    assert_response :success
    assert_select "a[href='mailto:hello@kinyattaproperties.com']"
  end
end
