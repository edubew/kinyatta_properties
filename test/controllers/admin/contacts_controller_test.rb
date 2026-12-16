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
end
