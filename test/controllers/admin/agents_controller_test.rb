require "test_helper"

class Admin::AgentsControllerTest < ActionDispatch::IntegrationTest
  NEW_AGENT = { name: "SAMPLE New Agent", email_address: "new-agent@example.com",
                phone: "0733000000", password: "a-long-test-password" }.freeze

  test "the owner sees the team" do
    sign_in_as users(:owner)

    get admin_agents_url

    assert_response :success
    assert_select "td", text: users(:agent).name
    assert_select "td", text: users(:owner).name
  end

  test "the owner can add an agent who can then sign in" do
    sign_in_as users(:owner)

    assert_difference "User.count", 1 do
      post admin_agents_url, params: { agent: NEW_AGENT }
    end

    assert_redirected_to admin_agents_url
    created = User.find_by!(email_address: "new-agent@example.com")
    assert created.agent?
    assert created.authenticate("a-long-test-password")
  end

  test "the form cannot be used to create another owner" do
    sign_in_as users(:owner)

    post admin_agents_url, params: { agent: NEW_AGENT.merge(role: "owner") }

    assert User.find_by!(email_address: "new-agent@example.com").agent?
  end

  test "a short starting password is rejected" do
    sign_in_as users(:owner)

    assert_no_difference "User.count" do
      post admin_agents_url, params: { agent: NEW_AGENT.merge(password: "short") }
    end

    assert_response :unprocessable_content
  end

  test "the owner can reset an agent's password and their open sessions end" do
    agent = users(:agent)
    agent.sessions.create!
    sign_in_as users(:owner)

    patch admin_agent_url(agent), params: { agent: { password: "another-long-password" } }

    assert_redirected_to admin_agents_url
    assert agent.reload.authenticate("another-long-password")
    assert_empty agent.sessions
  end

  test "leaving the password blank keeps the old one" do
    sign_in_as users(:owner)

    patch admin_agent_url(users(:agent)), params: { agent: { name: "SAMPLE Renamed", password: "" } }

    assert_redirected_to admin_agents_url
    assert_equal "SAMPLE Renamed", users(:agent).reload.name
    assert users(:agent).authenticate("password")
  end

  test "the owner can deactivate and reactivate an agent" do
    sign_in_as users(:owner)

    patch deactivate_admin_agent_url(users(:agent))
    assert_redirected_to admin_agents_url
    assert_not users(:agent).reload.active?

    patch reactivate_admin_agent_url(users(:agent))
    assert users(:agent).reload.active?
  end

  test "the owner account cannot be deactivated from the screen" do
    sign_in_as users(:owner)

    patch deactivate_admin_agent_url(users(:owner))

    assert_redirected_to admin_agents_url
    assert users(:owner).reload.active?
  end

  test "an agent cannot open the agents screens" do
    sign_in_as users(:agent)

    get admin_agents_url
    assert_response :not_found

    get new_admin_agent_url
    assert_response :not_found

    get edit_admin_agent_url(users(:owner))
    assert_response :not_found
  end

  test "an agent cannot add an agent" do
    sign_in_as users(:agent)

    assert_no_difference "User.count" do
      post admin_agents_url, params: { agent: NEW_AGENT }
    end

    assert_response :not_found
  end

  test "an agent cannot reset a password or deactivate anyone" do
    sign_in_as users(:agent)

    patch admin_agent_url(users(:owner)), params: { agent: { password: "hijacked-password-1" } }
    assert_response :not_found
    assert_not users(:owner).reload.authenticate("hijacked-password-1")

    patch deactivate_admin_agent_url(users(:agent))
    assert_response :not_found
    assert users(:agent).reload.active?
  end

  test "the agent role cannot be changed through the edit form" do
    sign_in_as users(:owner)

    get edit_admin_agent_url(users(:agent))

    assert_response :success
    assert_select "select[name='agent[role]']", count: 0
    assert_select "input[name='agent[role]']", count: 0
  end

  test "an agent cannot be promoted to owner through an update request" do
    sign_in_as users(:owner)

    patch admin_agent_url(users(:agent)), params: {
      agent: {
        name: "SAMPLE Updated Agent",
        role: "owner"
      }
    }

    assert_redirected_to admin_agents_url
    agent = users(:agent).reload

    assert_equal "SAMPLE Updated Agent", agent.name
    assert agent.agent?
  end
end
