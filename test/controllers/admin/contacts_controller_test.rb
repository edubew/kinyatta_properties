require "test_helper"

class Admin::ContactsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @agent_contact = Contact.create!(
      agent: users(:agent),
      name: "SAMPLE Agent Buyer",
      phone: "0712345001",
      contact_type: "buyer"
    )

    @owner_contact = Contact.create!(
      agent: users(:owner),
      name: "SAMPLE Owner Seller",
      phone: "0722345002",
      contact_type: "seller"
    )
  end

  test "an agent sees only their own contacts" do
    sign_in_as users(:agent)

    get admin_contacts_url

    assert_response :success
    assert_select "td", text: "SAMPLE Agent Buyer"
    assert_select "td", text: "SAMPLE Owner Seller", count: 0
  end

  test "the owner sees contacts belonging to all agents" do
    sign_in_as users(:owner)

    get admin_contacts_url

    assert_response :success
    assert_select "td", text: "SAMPLE Agent Buyer"
    assert_select "td", text: "SAMPLE Owner Seller"
  end

  test "an agent cannot view another agent's contact" do
    sign_in_as users(:agent)

    get admin_contact_url(@owner_contact)

    assert_response :not_found
  end

  test "an agent cannot edit another agent's contact" do
    sign_in_as users(:agent)

    get edit_admin_contact_url(@owner_contact)

    assert_response :not_found
  end

  test "creates a contact assigned to the signed-in agent" do
    sign_in_as users(:agent)

    assert_difference "Contact.count", 1 do
      post admin_contacts_url, params: {
        contact: {
          name: "SAMPLE New Buyer",
          phone: "0733000001",
          email: "buyer@example.com",
          contact_type: "buyer",
          agent_id: users(:owner).id
        }
      }
    end

    contact = Contact.find_by!(name: "SAMPLE New Buyer")

    assert_equal users(:agent).id, contact.agent_id
    assert_redirected_to admin_contact_url(contact)
  end

  test "searches contacts by name" do
    sign_in_as users(:agent)

    get admin_contacts_url, params: { q: "Agent Buyer" }

    assert_response :success
    assert_select "td", text: "SAMPLE Agent Buyer"
    assert_select "td", text: "SAMPLE Owner Seller", count: 0
  end

  test "filters contacts by type" do
    sign_in_as users(:agent)

    get admin_contacts_url, params: { contact_type: "buyer" }

    assert_response :success
    assert_select "td", text: "SAMPLE Agent Buyer"
    assert_select "td", text: "SAMPLE Owner Seller", count: 0
  end

  test "updates an existing contact" do
    sign_in_as users(:agent)

    patch admin_contact_url(@agent_contact), params: {
      contact: {
        name: "SAMPLE Updated Buyer"
      }
    }

    assert_redirected_to admin_contact_url(@agent_contact)
    assert_equal "SAMPLE Updated Buyer", @agent_contact.reload.name
  end

  test "shows validation errors for an invalid contact" do
    sign_in_as users(:agent)

    assert_no_difference "Contact.count" do
      post admin_contacts_url, params: {
        contact: {
          name: "",
          phone: "123",
          contact_type: "buyer"
        }
      }
    end

    assert_response :unprocessable_content
  end

  test "the stage filter lists only contacts at that stage" do
    @agent_contact.move_to_stage!("viewing", by: users(:agent))
    Contact.create!(agent: users(:agent), name: "SAMPLE Other Lead", phone: "0712345009", contact_type: "buyer")
    sign_in_as users(:agent)

    get admin_contacts_url, params: { stage: "viewing" }

    assert_response :success
    assert_select "td", text: "SAMPLE Agent Buyer"
    assert_select "td", text: "SAMPLE Other Lead", count: 0
    assert_select "select[name=stage] option[selected][value=viewing]"
  end

  test "an unknown stage filter is ignored" do
    sign_in_as users(:agent)

    get admin_contacts_url, params: { stage: "sold" }

    assert_response :success
    assert_select "td", text: "SAMPLE Agent Buyer"
  end

  test "the list shows each contact's stage" do
    sign_in_as users(:agent)

    get admin_contacts_url

    assert_select "td .badge--stage-new_lead", text: "New lead"
  end

  test "the new contact form asks where they came from and suggests a phone call" do
    sign_in_as users(:agent)

    get new_admin_contact_url

    assert_response :success
    assert_select "select[name=?] option[selected][value=?]", "contact[source]", "phone_call"
  end

  test "a new contact records where it came from and always starts as a new lead" do
    sign_in_as users(:agent)

    post admin_contacts_url, params: {
      contact: {
        name: "SAMPLE Referral",
        phone: "0733000002",
        contact_type: "buyer",
        source: "referral",
        stage: "client",
        converted_at: 1.day.ago
      }
    }

    contact = Contact.find_by!(name: "SAMPLE Referral")
    assert_equal "referral", contact.source
    assert_equal "new_lead", contact.stage
    assert_nil contact.converted_at
  end

  test "the contact page shows the pipeline and the logged activity" do
    @agent_contact.interactions.create!(kind: "call", body: "Spoke about Karen", user: users(:agent))
    sign_in_as users(:agent)

    get admin_contact_url(@agent_contact)

    assert_response :success
    assert_select "#pipeline .pipeline-steps__item.is-current", text: /New lead/
    assert_select "#pipeline form[action=?]", admin_contact_stage_path(@agent_contact), minimum: 3
    assert_select "#activity form[action=?]", admin_contact_interactions_path(@agent_contact)
    assert_select "#activity .activity-entry__kind", text: "Call"
    assert_select "#activity .activity-entry__body", text: /Spoke about Karen/
    assert_select "#activity .activity-entry__by", text: "by SAMPLE Agent"
  end

  test "the activity panel invites the first entry when there is none" do
    sign_in_as users(:agent)

    get admin_contact_url(@agent_contact)

    assert_select "#activity .activity-entry", count: 0
    assert_select "#activity .admin-empty-state"
  end

  test "an agent does not get the reassign form" do
    sign_in_as users(:agent)

    get admin_contact_url(@agent_contact)

    assert_select "form[action=?]", admin_contact_assignment_path(@agent_contact), count: 0
  end

  test "the owner gets the reassign form with the current agent selected" do
    sign_in_as users(:owner)

    get admin_contact_url(@agent_contact)

    assert_select "form[action=?]", admin_contact_assignment_path(@agent_contact), count: 1
    assert_select "#assign_agent option[selected]", text: "SAMPLE Agent"
  end

  test "a client has no stage forms and shows when they converted" do
    @agent_contact.move_to_stage!("client", by: users(:agent))
    sign_in_as users(:agent)

    get admin_contact_url(@agent_contact)

    assert_select "#pipeline form[action=?]", admin_contact_stage_path(@agent_contact), count: 0
    assert_select "#pipeline .pipeline-note", text: /Client since/
  end

  test "a lost contact can only be reopened" do
    @agent_contact.move_to_stage!("lost", by: users(:agent), lost_reason: "price")
    sign_in_as users(:agent)

    get admin_contact_url(@agent_contact)

    assert_select "#pipeline .pipeline-note", text: /price too high/i
    assert_select "#pipeline form[action=?]", admin_contact_stage_path(@agent_contact), count: 1
    assert_select "#pipeline input[type=submit][value=Reopen]"
  end

  test "the move form opens on the next stage along" do
    @agent_contact.move_to_stage!("viewing", by: users(:agent))
    sign_in_as users(:agent)

    get admin_contact_url(@agent_contact)

    assert_select "#move_stage option[selected]", text: "Negotiating"
    assert_select "#move_stage option", text: "Viewing arranged", count: 0
  end

  test "the move form makes you choose when there is no next stage" do
    @agent_contact.move_to_stage!("negotiating", by: users(:agent))
    sign_in_as users(:agent)

    get admin_contact_url(@agent_contact)

    assert_select "#move_stage option[value='']", text: "Choose a stage"
    assert_select "#move_stage[required]"
  end
end
