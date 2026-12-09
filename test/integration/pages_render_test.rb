require "test_helper"

# Smoke tests: every page opens without an error, for homes and for land.
# Typos inside views only show up when the page is rendered, and no other test renders these.
class PagesRenderTest < ActionDispatch::IntegrationTest
  setup do
    Property.update_all(status: "published")
  end

  test "public pages render for homes and land" do
    get root_url
    assert_response :success

    get properties_url
    assert_response :success

    Property.find_each do |property|
      get property_url(property)
      assert_response :success, "public page for #{property.title} failed"
    end
  end

  test "admin listing pages render for homes and land" do
    sign_in_as users(:owner)

    [ admin_root_url, admin_properties_url, new_admin_property_url, new_admin_property_url(kind: "land") ].each do |url|
      get url
      assert_response :success, "#{url} failed"
    end

    Property.find_each do |property|
      get admin_property_url(property)
      assert_response :success, "admin page for #{property.title} failed"

      get edit_admin_property_url(property)
      assert_response :success, "admin edit page for #{property.title} failed"
    end
  end

  test "admin enquiry pages render" do
    sign_in_as users(:owner)

    get admin_enquiries_url
    assert_response :success

    Enquiry.find_each do |enquiry|
      get admin_enquiry_url(enquiry)
      assert_response :success, "enquiry from #{enquiry.name} failed"
    end
  end

  test "admin agent pages render" do
    sign_in_as users(:owner)

    [ admin_agents_url, new_admin_agent_url ].each do |url|
      get url
      assert_response :success, "#{url} failed"
    end

    User.find_each do |user|
      get edit_admin_agent_url(user)
      assert_response :success, "edit page for #{user.name} failed"
    end
  end
end
