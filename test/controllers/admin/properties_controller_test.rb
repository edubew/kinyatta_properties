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

  # test "shows a property detail page" do
  #   property = properties(:sample_house)

  #   get admin_property_url(property)

  #   assert_response :success
  #   assert_select ".property-detail"
  #   assert_select "h1", property.title
  #   assert_select "dl.property-facts"
  #   assert_select ".badge--published", "Published"
  # end

  test "renders the new listing form" do
    get new_admin_property_url

    assert_response :success
    assert_select "form.property-form"
    assert_select "input[name='property[title]']"
    assert_select "select[name='property[kind]']"
  end

  test "renders the edit listing form" do
    property = properties(:sample_house)

    get edit_admin_property_url(property)

    assert_response :success
    assert_select "form.property-form"
    assert_select "input[name='property[title]']"
    assert_select "select[name='property[status]']"
    assert_select ".property-photo-manager"
  end

  test "updates an existing listing" do
    property = properties(:sample_house)

    patch admin_property_url(property), params: {
      property: {
        title: "Updated SAMPLE house",
        location: "Karen, Nairobi"
      }
    }

    assert_redirected_to admin_property_url(property)

    property.reload
    assert_equal "Updated SAMPLE house", property.title
    assert_equal "Karen, Nairobi", property.location
  end

  test "re-renders the edit form when an update is invalid" do
    property = properties(:sample_land)

    patch admin_property_url(property), params: {
      property: {
        land_size: "",
        land_size_unit: ""
      }
    }

    assert_response :unprocessable_content
    assert_select "form.property-form"
    assert_select ".property-form__errors"
  end

  test "the listing form has a date field for each check" do
    get edit_admin_property_url(properties(:sample_house))

    assert_response :success
    %w[title_searched_on site_visited_on seller_verified_on].each do |field|
      assert_select "input[type='date'][name='property[#{field}]']"
    end
  end

  test "records the date a check was completed" do
    property = properties(:sample_house)

    patch admin_property_url(property), params: { property: { title_searched_on: "2026-11-20" } }

    assert_redirected_to admin_property_url(property)
    assert_equal Date.new(2026, 11, 20), property.reload.title_searched_on
  end

  test "refuses a check dated in the future" do
    property = properties(:sample_house)

    patch admin_property_url(property), params: { property: { site_visited_on: (Date.current + 2).iso8601 } }

    assert_response :unprocessable_content
    assert_nil property.reload.site_visited_on
  end
end
