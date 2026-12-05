require "test_helper"

class PropertiesControllerTest < ActionDispatch::IntegrationTest
  test "shows published listings only" do
    get properties_url

    assert_response :success
    assert_select "a", "SAMPLE 3-bedroom house"
    assert_select "a", { text: "SAMPLE quarter-acre plot", count: 0 }
  end
end
