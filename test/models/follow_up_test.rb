require "test_helper"

class FollowUpTest < ActiveSupport::TestCase
  setup do
    @contact = Contact.create!(
      agent: users(:agent),
      name: "SAMPLE Buyer",
      phone: "0712345678"
    )
  end

  test "valid follow-up belongs to a contact" do
    follow_up = FollowUp.new(
      contact: @contact,
      title: "Call prospective buyer",
      due_on: Date.current + 1.day
    )

    assert_predicate follow_up, :valid?
    assert follow_up.pending?
  end

  test "requires a title and due date" do
    follow_up = FollowUp.new(contact: @contact)

    assert_not follow_up.valid?
    assert_includes follow_up.errors[:title], "can't be blank"
    assert_includes follow_up.errors[:due_on], "can't be blank"
  end

  test "records when a follow-up is completed" do
    follow_up = FollowUp.create!(
      contact: @contact,
      title: "Call prospective buyer",
      due_on: Date.current,
      status: "completed"
    )

    assert_not_nil follow_up.completed_at
    assert follow_up.completed?

    follow_up.update!(status: "pending")

    assert_nil follow_up.completed_at
    assert follow_up.pending?
  end

  test "follow-ups follow contact visibility" do
    follow_up = FollowUp.create!(
      contact: @contact,
      title: "Call prospective buyer",
      due_on: Date.current + 1.day
    )

    assert_includes FollowUp.visible_to(users(:agent)), follow_up
    assert_includes FollowUp.visible_to(users(:owner)), follow_up

    owner_contact = Contact.create!(
      agent: users(:owner),
      name: "SAMPLE Owner Contact",
      phone: "0722345678"
    )

    owner_follow_up = FollowUp.create!(
      contact: owner_contact,
      title: "Call seller",
      due_on: Date.current + 1.day
    )

    assert_not_includes FollowUp.visible_to(users(:agent)), owner_follow_up
    assert_includes FollowUp.visible_to(users(:owner)), owner_follow_up
  end

  test "enquiry must belong to the same contact" do
    enquiry = enquiries(:sample_enquiry)

    follow_up = FollowUp.new(
      contact: @contact,
      enquiry: enquiry,
      title: "Discuss property",
      due_on: Date.current + 1.day
    )

    assert_not follow_up.valid?
    assert_includes follow_up.errors[:enquiry],
      "must be associated with this contact"

    enquiry.update!(contact: @contact)

    assert_predicate follow_up, :valid?
  end
end
