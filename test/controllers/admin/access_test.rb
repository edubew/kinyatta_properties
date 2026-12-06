require "test_helper"

class Admin::AccessTest < ActionDispatch::IntegrationTest
  test "a visitor who is not signed in is sent to the login page" do
    get admin_root_url

    assert_redirected_to new_session_url
  end

  test "the public site needs no login" do
    get properties_url

    assert_response :success
  end
end
