require "test_helper"

class Admin::PipelineControllerTest < ActionDispatch::IntegrationTest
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
      contact_type: "seller"
    )
  end

  test "an agent sees only their own contacts on the board" do
    sign_in_as users(:agent)

    get admin_pipeline_url

    assert_response :success
    assert_select ".pipeline-card__name", text: "SAMPLE Agent Lead"
    assert_select ".pipeline-card__name", text: "SAMPLE Owner Lead", count: 0
    assert_select ".pipeline-card__agent", count: 0
  end

  test "the owner sees every contact and who has it" do
    sign_in_as users(:owner)

    get admin_pipeline_url

    assert_response :success
    assert_select ".pipeline-card__name", text: "SAMPLE Agent Lead"
    assert_select ".pipeline-card__name", text: "SAMPLE Owner Lead"
    assert_select ".pipeline-card__agent", text: "SAMPLE Agent"
  end

  test "each contact sits in the column for its stage" do
    @agent_lead.move_to_stage!("viewing", by: users(:agent))
    @owner_lead.move_to_stage!("client", by: users(:owner))
    sign_in_as users(:owner)

    get admin_pipeline_url

    assert_select "#stage-viewing .pipeline-card__name", text: "SAMPLE Agent Lead"
    assert_select "#stage-viewing .pipeline-column__count", text: "1"
    assert_select "#stage-client .pipeline-card__name", text: "SAMPLE Owner Lead"
    assert_select "#stage-new_lead .pipeline-card", count: 0
    assert_select "#stage-new_lead .pipeline-column__empty"
  end

  test "the quietest open lead is listed first" do
    Contact.create!(
      agent: users(:agent), name: "SAMPLE Quiet Lead", phone: "0712345103",
      contact_type: "buyer", created_at: 5.days.ago
    )
    sign_in_as users(:agent)

    get admin_pipeline_url

    names = css_select("#stage-new_lead .pipeline-card__name").map(&:text)
    assert_equal [ "SAMPLE Quiet Lead", "SAMPLE Agent Lead" ], names
  end

  test "a lead with no activity for a week is marked as needing attention" do
    Contact.create!(
      agent: users(:agent), name: "SAMPLE Cold Lead", phone: "0712345104",
      contact_type: "buyer", created_at: 10.days.ago
    )
    sign_in_as users(:agent)

    get admin_pipeline_url

    assert_select ".pipeline-card--stale .pipeline-card__name", text: "SAMPLE Cold Lead"
    assert_select ".pipeline-card--stale", count: 1
    assert_select ".pipeline-toggle__link", text: "Needs attention (1)"
  end

  test "the attention view lists only the cold leads and hides the closed columns" do
    Contact.create!(
      agent: users(:agent), name: "SAMPLE Cold Lead", phone: "0712345104",
      contact_type: "buyer", created_at: 10.days.ago
    )
    sign_in_as users(:agent)

    get admin_pipeline_url, params: { attention: "1" }

    assert_response :success
    assert_select ".pipeline-card__name", text: "SAMPLE Cold Lead"
    assert_select ".pipeline-card__name", text: "SAMPLE Agent Lead", count: 0
    assert_select "#stage-client", count: 0
    assert_select "#stage-lost", count: 0
    assert_select ".pipeline-toggle__link.is-active", text: /Needs attention/
  end

  test "a follow-up that is booked keeps a quiet lead off the attention list" do
    cold = Contact.create!(
      agent: users(:agent), name: "SAMPLE Cold Lead", phone: "0712345104",
      contact_type: "buyer", created_at: 10.days.ago
    )
    FollowUp.create!(contact: cold, title: "Call back", due_on: Date.current + 2)
    sign_in_as users(:agent)

    get admin_pipeline_url

    assert_select ".pipeline-card--stale", count: 0
    assert_select ".pipeline-toggle__link", text: "Needs attention (0)"
  end

  test "a column shows 25 contacts and links to the full list" do
    27.times do |index|
      Contact.create!(
        agent: users(:agent), name: "SAMPLE Bulk #{index}",
        phone: format("07130%05d", index), contact_type: "buyer"
      )
    end
    sign_in_as users(:agent)

    get admin_pipeline_url

    # 27 bulk contacts plus the one from setup
    assert_select "#stage-new_lead .pipeline-column__count", text: "28"
    assert_select "#stage-new_lead .pipeline-card", count: 25
    assert_select "#stage-new_lead a.pipeline-column__more[href=?]",
      admin_contacts_path(stage: "new_lead"), text: "View all 28"
  end

  test "a visitor who is not signed in is sent to the login page" do
    get admin_pipeline_url

    assert_redirected_to new_session_url
  end

  test "the attention view says how many quiet leads it is showing when a column overflows" do
    27.times do |index|
      Contact.create!(
        agent: users(:agent), name: "SAMPLE Cold #{index}",
        phone: format("07140%05d", index), contact_type: "buyer", created_at: 10.days.ago
      )
    end
    sign_in_as users(:agent)

    get admin_pipeline_url, params: { attention: "1" }

    assert_select "#stage-new_lead .pipeline-card", count: 25
    assert_select "#stage-new_lead .pipeline-column__note", text: /Showing 25 of 27 quiet leads/
    assert_select "#stage-new_lead a.pipeline-column__more", text: "See everyone at this stage"
  end
end
