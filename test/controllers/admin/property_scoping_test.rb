require "test_helper"

class Admin::PropertyScopingTest < ActionDispatch::IntegrationTest
  setup do
    @house = properties(:sample_house) # belongs to the agent
    @land = properties(:sample_land)   # belongs to the owner
  end

  test "an agent's listings page shows only their own listings" do
    sign_in_as users(:agent)

    get admin_properties_url

    assert_response :success
    assert_includes response.body, ERB::Util.html_escape(@house.title)
    assert_not_includes response.body, ERB::Util.html_escape(@land.title)
  end

  test "the owner's listings page shows every listing" do
    sign_in_as users(:owner)

    get admin_properties_url

    assert_response :success
    assert_includes response.body, ERB::Util.html_escape(@house.title)
    assert_includes response.body, ERB::Util.html_escape(@land.title)
  end

  test "an agent can open and update their own listing" do
    sign_in_as users(:agent)

    get admin_property_url(@house)
    assert_response :success

    patch admin_property_url(@house), params: { property: { title: "SAMPLE renamed" } }
    assert_redirected_to admin_property_url(@house)
    assert_equal "SAMPLE renamed", @house.reload.title
  end

  test "someone else's listing looks like it does not exist" do
    sign_in_as users(:agent)

    get admin_property_url(@land)

    assert_response :not_found
  end

  test "an agent cannot open the edit form of someone else's listing" do
    sign_in_as users(:agent)

    get edit_admin_property_url(@land)

    assert_response :not_found
  end

  test "an agent cannot update someone else's listing" do
    sign_in_as users(:agent)

    patch admin_property_url(@land), params: { property: { title: "SAMPLE hijacked" } }

    assert_response :not_found
    assert_not_equal "SAMPLE hijacked", @land.reload.title
  end

  test "the owner can open a listing that belongs to an agent" do
    sign_in_as users(:owner)

    get admin_property_url(@house)

    assert_response :success
  end
end
