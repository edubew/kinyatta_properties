require "test_helper"

class Admin::ContactStagesControllerTest < ActionDispatch::IntegrationTest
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

  test "an agent moves their own lead and the move lands in its history" do
    sign_in_as users(:agent)

    assert_difference -> { @agent_lead.interactions.count }, 1 do
      patch admin_contact_stage_url(@agent_lead), params: { stage: "contacted", note: "Rang him back" }
    end

    assert_redirected_to admin_contact_url(@agent_lead)
    assert_equal "Moved to contacted.", flash[:notice]
    assert_equal "contacted", @agent_lead.reload.stage

    entry = @agent_lead.interactions.newest_first.first
    assert_equal "stage_change", entry.kind
    assert_equal %w[new_lead contacted], [ entry.from_stage, entry.to_stage ]
    assert_equal "Rang him back", entry.body
    assert_equal users(:agent), entry.user
  end

  test "an agent cannot move another agent's lead" do
    sign_in_as users(:agent)

    assert_no_difference "Interaction.count" do
      patch admin_contact_stage_url(@owner_lead), params: { stage: "contacted" }
    end

    assert_response :not_found
    assert_equal "new_lead", @owner_lead.reload.stage
  end

  test "the owner can move any lead" do
    sign_in_as users(:owner)

    patch admin_contact_stage_url(@agent_lead), params: { stage: "viewing" }

    assert_equal "viewing", @agent_lead.reload.stage
    assert_equal users(:owner), @agent_lead.interactions.newest_first.first.user
  end

  test "marking a lead as lost needs a reason" do
    sign_in_as users(:agent)

    assert_no_difference "Interaction.count" do
      patch admin_contact_stage_url(@agent_lead), params: { stage: "lost" }
    end

    assert_redirected_to admin_contact_url(@agent_lead)
    assert_match(/reason/i, flash[:alert])
    assert_equal "new_lead", @agent_lead.reload.stage
  end

  test "a lost lead keeps its reason and note" do
    sign_in_as users(:agent)

    patch admin_contact_stage_url(@agent_lead),
      params: { stage: "lost", lost_reason: "price", note: "Wanted it for 30M" }

    assert_equal "SAMPLE Agent Lead was marked as lost.", flash[:notice]

    @agent_lead.reload
    assert_equal "lost", @agent_lead.stage
    assert_equal "price", @agent_lead.lost_reason
    assert_equal "Wanted it for 30M", @agent_lead.interactions.newest_first.first.body
  end

  test "a lost lead can be reopened and the reason is cleared" do
    @agent_lead.move_to_stage!("lost", by: users(:agent), lost_reason: "no_response")
    sign_in_as users(:agent)

    patch admin_contact_stage_url(@agent_lead), params: { stage: "contacted" }

    @agent_lead.reload
    assert_equal "contacted", @agent_lead.stage
    assert_nil @agent_lead.lost_reason
  end

  test "converting a lead to a client dates it and keeps the history" do
    @agent_lead.interactions.create!(kind: "call", body: "First call", user: users(:agent))
    sign_in_as users(:agent)

    patch admin_contact_stage_url(@agent_lead), params: { stage: "client" }

    assert_equal "SAMPLE Agent Lead is now a client.", flash[:notice]

    @agent_lead.reload
    assert_equal "client", @agent_lead.stage
    assert_not_nil @agent_lead.converted_at
    assert_equal %w[call stage_change], @agent_lead.interactions.order(:id).map(&:kind)
    assert_includes @agent_lead.interactions.map(&:body), "First call"
  end

  test "a client cannot be moved back to a lead" do
    @agent_lead.move_to_stage!("client", by: users(:agent))
    sign_in_as users(:agent)

    assert_no_difference "Interaction.count" do
      patch admin_contact_stage_url(@agent_lead), params: { stage: "contacted" }
    end

    assert_redirected_to admin_contact_url(@agent_lead)
    assert flash[:alert].present?
    assert_equal "client", @agent_lead.reload.stage
  end

  test "an unknown stage is refused" do
    sign_in_as users(:agent)

    assert_no_difference "Interaction.count" do
      patch admin_contact_stage_url(@agent_lead), params: { stage: "sold" }
    end

    assert_redirected_to admin_contact_url(@agent_lead)
    assert_equal "That stage does not exist.", flash[:alert]
    assert_equal "new_lead", @agent_lead.reload.stage
  end

  test "moving a lead to the stage it is already in writes nothing" do
    sign_in_as users(:agent)

    assert_no_difference "Interaction.count" do
      patch admin_contact_stage_url(@agent_lead), params: { stage: "new_lead" }
    end

    assert_redirected_to admin_contact_url(@agent_lead)
    assert_equal "Already at New lead.", flash[:notice]
  end

  test "a visitor who is not signed in cannot move a lead" do
    patch admin_contact_stage_url(@agent_lead), params: { stage: "contacted" }

    assert_redirected_to new_session_url
    assert_equal "new_lead", @agent_lead.reload.stage
  end
end
