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
end
