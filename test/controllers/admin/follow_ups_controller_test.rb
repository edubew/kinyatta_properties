require "test_helper"

class Admin::FollowUpsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @agent_contact = Contact.create!(
      agent: users(:agent),
      name: "SAMPLE Agent Buyer",
      phone: "0712345001"
    )

    @owner_contact = Contact.create!(
      agent: users(:owner),
      name: "SAMPLE Owner Seller",
      phone: "0722345002"
    )

    @agent_follow_up = FollowUp.create!(
      contact: @agent_contact,
      title: "SAMPLE Call buyer",
      due_on: Date.current + 1.day
    )

    @owner_follow_up = FollowUp.create!(
      contact: @owner_contact,
      title: "SAMPLE Call seller",
      due_on: Date.current + 2.days
    )
  end

  test "an agent sees only their own follow-ups" do
    sign_in_as users(:agent)

    get admin_follow_ups_url

    assert_response :success
    assert_select "h3", "SAMPLE Call buyer"
    assert_select "h3", { text: "SAMPLE Call seller", count: 0 }
  end

  test "the owner sees follow-ups belonging to all agents" do
    sign_in_as users(:owner)

    get admin_follow_ups_url

    assert_response :success
    assert_select "h3", "SAMPLE Call buyer"
    assert_select "h3", "SAMPLE Call seller"
  end

  test "an agent cannot edit another agent's follow-up" do
    sign_in_as users(:agent)

    get edit_admin_follow_up_url(@owner_follow_up)

    assert_response :not_found
  end

  test "creates a follow-up for the signed-in agent's contact" do
    sign_in_as users(:agent)

    assert_difference "FollowUp.count", 1 do
      post admin_follow_ups_url, params: {
        follow_up: {
          contact_id: @agent_contact.id,
          title: "SAMPLE Discuss viewing",
          due_on: Date.current + 3.days
        }
      }
    end

    follow_up = FollowUp.order(:id).last

    assert_equal @agent_contact.id, follow_up.contact_id
    assert_redirected_to admin_follow_ups_url
  end

  test "an agent cannot create a follow-up for another agent's contact" do
    sign_in_as users(:agent)

    assert_no_difference "FollowUp.count" do
      post admin_follow_ups_url, params: {
        follow_up: {
          contact_id: @owner_contact.id,
          title: "SAMPLE Unauthorized follow-up",
          due_on: Date.current + 3.days
        }
      }
    end

    assert_response :not_found
  end

  test "marks a follow-up as completed" do
    sign_in_as users(:agent)

    patch complete_admin_follow_up_url(@agent_follow_up)

    assert_redirected_to admin_follow_ups_url
    assert @agent_follow_up.reload.completed?
    assert_not_nil @agent_follow_up.completed_at
  end

  test "an agent cannot complete another agent's follow-up" do
    sign_in_as users(:agent)

    patch complete_admin_follow_up_url(@owner_follow_up)

    assert_response :not_found
    assert @owner_follow_up.reload.pending?
  end
end
