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
    get properties_url, params: { kind: "house", beds: "3" }

    assert_response :success
    assert_select "a", "SAMPLE 3-bedroom house"
  end
end
