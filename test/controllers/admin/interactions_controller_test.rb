require "test_helper"

class Admin::InteractionsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @agent_lead = Contact.create!(
      agent: users(:agent),
      name: "SAMPLE Agent Lead",
      phone: "0712345101",
      contact_type: "buyer"
    )

    @owner_lead = Contact.create!(
      agent: users(:owner),
      name: "SAMPLE Owner Lead",
      phone: "0722345102",
      contact_type: "buyer"
    )
  end

  test "an agent logs a call on their own contact" do
    sign_in_as users(:agent)

    assert_difference -> { @agent_lead.interactions.count }, 1 do
      post admin_contact_interactions_url(@agent_lead),
        params: { interaction: { kind: "call", body: "Talked through the Karen shortlist" } }
    end

    assert_redirected_to admin_contact_url(@agent_lead, anchor: "activity")
    assert_equal "Activity logged.", flash[:notice]

    entry = @agent_lead.interactions.newest_first.first
    assert_equal "call", entry.kind
    assert_equal "Talked through the Karen shortlist", entry.body
    assert_equal users(:agent), entry.user
  end

  test "an entry with nothing written in it is refused" do
    sign_in_as users(:agent)

    assert_no_difference "Interaction.count" do
      post admin_contact_interactions_url(@agent_lead),
        params: { interaction: { kind: "note", body: "   " } }
    end

    assert_redirected_to admin_contact_url(@agent_lead, anchor: "activity")
    assert flash[:alert].present?
  end

  test "an over-long entry is refused" do
    sign_in_as users(:agent)

    assert_no_difference "Interaction.count" do
      post admin_contact_interactions_url(@agent_lead),
        params: { interaction: { kind: "note", body: "a" * 2001 } }
    end

    assert flash[:alert].present?
  end

  test "entries the system writes cannot be forged from the form" do
    sign_in_as users(:agent)

    %w[stage_change enquiry assignment nonsense].each do |kind|
      assert_no_difference "Interaction.count" do
        post admin_contact_interactions_url(@agent_lead),
          params: { interaction: { kind: kind, body: "Pretend this happened" } }
      end

      assert flash[:alert].present?, "expected #{kind} to be refused"
    end
  end

  test "an agent cannot log on another agent's contact" do
    sign_in_as users(:agent)

    assert_no_difference "Interaction.count" do
      post admin_contact_interactions_url(@owner_lead),
        params: { interaction: { kind: "note", body: "Should not land" } }
    end

    assert_response :not_found
  end

  test "the owner can log on any contact" do
    sign_in_as users(:owner)

    assert_difference -> { @agent_lead.interactions.count }, 1 do
      post admin_contact_interactions_url(@agent_lead),
        params: { interaction: { kind: "meeting", body: "Met at the Westlands office" } }
    end

    assert_equal users(:owner), @agent_lead.interactions.newest_first.first.user
  end

  test "a visitor who is not signed in cannot log anything" do
    assert_no_difference "Interaction.count" do
      post admin_contact_interactions_url(@agent_lead),
        params: { interaction: { kind: "note", body: "Hello" } }
    end

    assert_redirected_to new_session_url
  end
end
