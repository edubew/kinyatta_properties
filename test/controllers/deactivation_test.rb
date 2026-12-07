require "test_helper"

class DeactivationTest < ActionDispatch::IntegrationTest
  test "a deactivated agent cannot sign in" do
    users(:agent).deactivate!

    post session_url, params: { email_address: users(:agent).email_address, password: "password" }

    assert_redirected_to new_session_url
    assert_nil cookies[:session_id]
  end

  test "a session that is still open stops working once the agent is deactivated" do
    sign_in_as users(:agent)
    get admin_root_url
    assert_response :success

    # Deliberately skips deactivate!, so no sessions are destroyed.
    users(:agent).update!(deactivated_at: Time.current)

    get admin_root_url
    assert_redirected_to new_session_url
  end
end
