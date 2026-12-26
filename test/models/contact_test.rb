require "test_helper"

class ContactTest < ActiveSupport::TestCase
  test "valid contact belongs to an agent" do
    contact = Contact.new(
      agent: users(:agent),
      name: "SAMPLE Buyer",
      phone: "0712 345 678",
      email: "BUYER@EXAMPLE.COM"
    )

    assert_predicate contact, :valid?
    assert_equal "+254712345678", contact.phone
    assert_equal "buyer@example.com", contact.email
    assert contact.buyer?
  end

  test "rejects an invalid phone number" do
    contact = Contact.new(
      agent: users(:agent),
      name: "SAMPLE Buyer",
      phone: "123"
    )

    assert_not contact.valid?
    assert_includes contact.errors[:phone], "should be a valid phone number"
  end

  test "prevents duplicate phone numbers for the same agent" do
    Contact.create!(
      agent: users(:agent),
      name: "SAMPLE Buyer",
      phone: "0712345678"
    )

    duplicate = Contact.new(
      agent: users(:agent),
      name: "SAMPLE Buyer Two",
      phone: "+254712345678"
    )

    assert_not duplicate.valid?
    assert_includes duplicate.errors[:phone], "has already been taken"
  end

  test "agents only see their own contacts" do
    agent_contact = Contact.create!(
      agent: users(:agent),
      name: "SAMPLE Agent Contact",
      phone: "0712345678"
    )

    owner_contact = Contact.create!(
      agent: users(:owner),
      name: "SAMPLE Owner Contact",
      phone: "0722345678"
    )

    assert_includes Contact.visible_to(users(:agent)), agent_contact
    assert_not_includes Contact.visible_to(users(:agent)), owner_contact

    assert_includes Contact.visible_to(users(:owner)), agent_contact
    assert_includes Contact.visible_to(users(:owner)), owner_contact
  end

  def create_lead(attributes = {})
    Contact.create!({ agent: users(:agent), name: "SAMPLE Lead", phone: "0712345678" }.merge(attributes))
  end

  test "a new contact starts as a new lead from an unknown source" do
    contact = create_lead

    assert_predicate contact, :stage_new_lead?
    assert_predicate contact, :source_other?
    assert_predicate contact, :open?
    assert_nil contact.converted_at
  end

  test "rejects a stage or source that does not exist" do
    contact = Contact.new(agent: users(:agent), name: "SAMPLE Lead", phone: "0712345678", stage: "won", source: "billboard")

    assert_not contact.valid?
    assert_includes contact.errors.attribute_names, :stage
    assert_includes contact.errors.attribute_names, :source
  end

  test "moving a contact to another stage is written into its history" do
    contact = create_lead

    contact.move_to_stage!("contacted", by: users(:agent), note: "Picked up on the second ring")

    assert_predicate contact.reload, :stage_contacted?
    assert_not_nil contact.stage_changed_at

    entry = contact.interactions.sole
    assert_equal "stage_change", entry.kind
    assert_equal %w[new_lead contacted], [ entry.from_stage, entry.to_stage ]
    assert_equal "Picked up on the second ring", entry.body
    assert_equal users(:agent), entry.user
  end

  test "moving to the stage it is already in changes nothing" do
    contact = create_lead

    assert_no_difference "Interaction.count" do
      contact.move_to_stage!("new_lead", by: users(:agent))
    end
  end

  test "an unknown stage is refused" do
    assert_raises(ArgumentError) { create_lead.move_to_stage!("won", by: users(:agent)) }
  end

  test "becoming a client is recorded once and keeps the history that led there" do
    contact = create_lead
    contact.interactions.create!(kind: "call", body: "First call", user: users(:agent))

    contact.move_to_stage!("client", by: users(:agent))

    contact.reload
    assert_predicate contact, :stage_client?
    assert_not_nil contact.converted_at
    assert_equal %w[call stage_change], contact.interactions.order(:id).pluck(:kind)
  end

  test "a client cannot be moved back to the pipeline" do
    contact = create_lead
    contact.move_to_stage!("client", by: users(:agent))

    assert_no_difference "Interaction.count" do
      assert_raises(ActiveRecord::RecordInvalid) { contact.move_to_stage!("contacted", by: users(:agent)) }
      assert_raises(ActiveRecord::RecordInvalid) { contact.move_to_stage!("lost", by: users(:agent), lost_reason: "price") }
    end

    assert_predicate contact.reload, :stage_client?
  end

  test "a lost contact needs a reason, and reopening clears it" do
    contact = create_lead

    assert_no_difference "Interaction.count" do
      assert_raises(ActiveRecord::RecordInvalid) { contact.move_to_stage!("lost", by: users(:agent)) }
    end
    assert_predicate contact.reload, :stage_new_lead?

    contact.move_to_stage!("lost", by: users(:agent), lost_reason: "price")
    assert_equal "Price too high", contact.reload.lost_reason_label

    contact.move_to_stage!("contacted", by: users(:agent))
    assert_nil contact.reload.lost_reason
    assert_not_predicate contact, :stage_lost?
  end

  test "reassigning a contact records who moved it and to whom" do
    contact = create_lead

    contact.reassign_to!(users(:owner), by: users(:owner))

    assert_equal users(:owner), contact.reload.agent
    assert_equal "Reassigned from SAMPLE Agent to SAMPLE Owner.", contact.interactions.sole.body
  end

  test "a contact cannot be reassigned to a deactivated agent or to someone who already has that number" do
    contact = create_lead(agent: users(:owner))
    users(:agent).deactivate!

    assert_raises(ActiveRecord::RecordInvalid) { contact.reassign_to!(users(:agent), by: users(:owner)) }
    assert_equal users(:owner), contact.reload.agent

    users(:agent).reactivate!
    create_lead(name: "SAMPLE Same Number", phone: "0712345678")
    assert_raises(ActiveRecord::RecordInvalid) { contact.reassign_to!(users(:agent), by: users(:owner)) }
    assert_empty contact.interactions
  end

  test "a lead with no activity and nothing scheduled goes stale after a week" do
    lead = create_lead
    lead.update_columns(created_at: 8.days.ago)

    assert_includes Contact.stale, lead

    lead.interactions.create!(kind: "call", body: "Called, no answer", user: users(:agent))
    assert_not_includes Contact.stale, lead
  end

  test "a pending follow-up, a recent stage change or a closed stage stops a lead being stale" do
    scheduled = create_lead(name: "SAMPLE Scheduled", phone: "0712345001")
    moved = create_lead(name: "SAMPLE Moved", phone: "0712345002")
    client = create_lead(name: "SAMPLE Client", phone: "0712345003", stage: "client")
    [ scheduled, moved, client ].each { |contact| contact.update_columns(created_at: 30.days.ago) }

    FollowUp.create!(contact: scheduled, title: "Call back", due_on: Date.current + 2)
    moved.update_columns(stage_changed_at: 1.day.ago)

    assert_empty Contact.stale
  end

  test "the last activity is the latest of creation, stage change and logged activity" do
    lead = create_lead
    lead.update_columns(created_at: 10.days.ago)
    lead.interactions.create!(kind: "note", body: "Spoke today", user: users(:agent))

    assert_in_delta Time.current.to_f, lead.last_activity_at.to_f, 5
    assert_in_delta Time.current.to_f, Contact.with_last_activity.find(lead.id).last_activity_at.to_f, 5
  end

  test "an enquiry is added to the history once, with what the visitor asked for" do
    lead = create_lead
    enquiry = enquiries(:sample_enquiry)

    lead.log_enquiry!(enquiry)
    lead.log_enquiry!(enquiry)

    entry = lead.interactions.sole
    assert_equal "enquiry", entry.kind
    assert_equal enquiry, entry.enquiry
    assert_includes entry.body, properties(:sample_house).title
    assert_includes entry.body, enquiry.message
    assert_in_delta enquiry.created_at.to_f, entry.occurred_at.to_f, 1
  end
end
