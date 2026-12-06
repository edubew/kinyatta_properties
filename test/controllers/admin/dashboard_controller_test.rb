require "test_helper"

class Admin::DashboardControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:owner) }
  test "should get show" do
    get admin_root_url
    assert_response :success
  end
end
