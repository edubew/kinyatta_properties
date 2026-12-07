require "test_helper"

class Admin::SidebarTest < ActionDispatch::IntegrationTest
  test "an agent's enquiry badge counts only their own enquiries" do
    sign_in_as users(:agent)

    get admin_root_url

    assert_select ".admin-nav .badge--pending", text: "1"
  end

  test "the owner's enquiry badge counts every enquiry" do
    sign_in_as users(:owner)

    get admin_root_url

    assert_select ".admin-nav .badge--pending", text: "2"
  end

  test "an agent does not see the Agents link" do
    sign_in_as users(:agent)

    get admin_root_url

    assert_select ".admin-nav a[href=?]", admin_agents_path, count: 0
  end

  test "the owner sees the Agents link" do
    sign_in_as users(:owner)

    get admin_root_url

    assert_select ".admin-nav a[href=?]", admin_agents_path
  end
end
