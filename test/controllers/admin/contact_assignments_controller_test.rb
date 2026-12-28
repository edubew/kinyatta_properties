require "test_helper"

class Admin::ContactAssignmentsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @second_agent = User.create!(
      name: "SAMPLE Second Agent",
      email_address: "second-agent@example.com",
      phone: "0700000003",
      role: "agent",
      password: "password-123456"
    )

    @lead = Contact.create!(
      agent: users(:agent),
      name: "SAMPLE Agent Lead",
      phone: "0712345101",
      contact_type: "buyer"
    )
  end

  test "the owner hands a contact to another agent and it is recorded" do
    sign_in_as users(:owner)

    assert_difference -> { @lead.interactions.count }, 1 do
      patch admin_contact_assignment_url(@lead), params: { agent_id: @second_agent.id }
    end

    assert_redirected_to admin_contact_url(@lead)
    assert_equal "SAMPLE Agent Lead is assigned to SAMPLE Second Agent.", flash[:notice]
    assert_equal @second_agent, @lead.reload.agent

    entry = @lead.interactions.newest_first.first
    assert_equal "assignment", entry.kind
    assert_equal users(:owner), entry.user
    assert_includes entry.body, "SAMPLE Agent"
    assert_includes entry.body, "SAMPLE Second Agent"
  end

  test "the previous agent loses sight of the contact and the new one gains it" do
    sign_in_as users(:owner)
    patch admin_contact_assignment_url(@lead), params: { agent_id: @second_agent.id }

    assert_not_includes Contact.visible_to(users(:agent)), @lead
    assert_includes Contact.visible_to(@second_agent), @lead
  end

  test "an agent cannot reassign a contact, not even their own" do
    sign_in_as users(:agent)

    assert_no_difference "Interaction.count" do
      patch admin_contact_assignment_url(@lead), params: { agent_id: @second_agent.id }
    end

    assert_response :not_found
    assert_equal users(:agent), @lead.reload.agent
  end

  test "a deactivated agent cannot be handed a contact" do
    @second_agent.update!(deactivated_at: Time.current)
    sign_in_as users(:owner)

    assert_no_difference "Interaction.count" do
      patch admin_contact_assignment_url(@lead), params: { agent_id: @second_agent.id }
    end

    assert_response :not_found
    assert_equal users(:agent), @lead.reload.agent
  end

  test "a contact cannot be handed to an agent who already has that phone number" do
    Contact.create!(
      agent: @second_agent,
      name: "SAMPLE Same Number",
      phone: "0712345101",
      contact_type: "buyer"
    )
    sign_in_as users(:owner)

    assert_no_difference "Interaction.count" do
      patch admin_contact_assignment_url(@lead), params: { agent_id: @second_agent.id }
    end

    assert_redirected_to admin_contact_url(@lead)
    assert flash[:alert].present?
    assert_equal users(:agent), @lead.reload.agent
  end

  test "handing a contact to the agent who already has it writes nothing" do
    sign_in_as users(:owner)

    assert_no_difference "Interaction.count" do
      patch admin_contact_assignment_url(@lead), params: { agent_id: users(:agent).id }
    end

    assert_redirected_to admin_contact_url(@lead)
  end

  test "a visitor who is not signed in cannot reassign" do
    patch admin_contact_assignment_url(@lead), params: { agent_id: @second_agent.id }

    assert_redirected_to new_session_url
    assert_equal users(:agent), @lead.reload.agent
  end
end
