require "test_helper"

class Admin::DashboardControllerTest < ActionDispatch::IntegrationTest
  test "should get show" do
    get admin_root_url
    assert_response :success
  end
end
