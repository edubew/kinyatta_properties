require "test_helper"

class Admin::PropertiesControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:owner) }

  test "lists properties" do
    get admin_properties_url

    assert_response :success
    assert_select "a", "SAMPLE 3-bedroom house"
  end

  test "creates a land listing" do
    assert_difference("Property.count", 1) do
      post admin_properties_url, params: { property: {
        title: "SAMPLE plot", kind: "land", location: "Sample location",
        land_size: "0.5", land_size_unit: "acres"
      } }
    end

    assert_redirected_to admin_property_url(Property.last)
  end

  test "shows the form again when land has no size" do
    assert_no_difference("Property.count") do
      post admin_properties_url, params: { property: {
        title: "SAMPLE plot", kind: "land", location: "Sample location"
      } }
    end

    assert_response :unprocessable_content
  end


test "filters listings by property type and status" do
  get admin_properties_url, params: {
    kind: "land",
    status: "draft"
  }

  assert_response :success
  assert_select "a", "SAMPLE quarter-acre plot"
  assert_select "a", text: "SAMPLE 3-bedroom house", count: 0
end

test "ignores invalid property filters" do
  get admin_properties_url, params: {
    kind: "castle",
    status: "unavailable"
  }

  assert_response :success
  assert_select "a", "SAMPLE 3-bedroom house"
  assert_select "a", "SAMPLE quarter-acre plot"
end

end
