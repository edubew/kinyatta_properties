require "test_helper"

class Admin::EnquiryAlertsTest < ActionDispatch::IntegrationTest
  setup do
    @enquiry = enquiries(:sample_enquiry) # on the agent's listing
    Notifications::EnquiryAlert.new(@enquiry).call
  end

  test "opening the enquiry marks the person's own alert as read" do
    sign_in_as users(:agent)

    get admin_enquiry_url(@enquiry)

    assert_response :success
    assert Notification.find_by!(recipient: users(:agent), subject: @enquiry).read?
  end

  test "opening it does not mark anyone else's alert as read" do
    sign_in_as users(:agent)

    get admin_enquiry_url(@enquiry)

    assert_not Notification.find_by!(recipient: users(:owner), subject: @enquiry).read?
  end

  test "the sidebar count drops once the enquiry has been opened" do
    sign_in_as users(:agent)

    get admin_root_url
    assert_select ".admin-nav a[href=?] .badge--unread", admin_notifications_path, text: "1"

    get admin_enquiry_url(@enquiry)
    get admin_root_url
    assert_select ".admin-nav a[href=?] .badge--unread", admin_notifications_path, count: 0
  end

  test "the owner sees who was told and how" do
    sign_in_as users(:owner)

    get admin_enquiry_url(@enquiry)

    assert_select ".enquiry-alerts"
    assert_select ".alert-recipients__item", count: 2
    assert_select ".alert-recipients__name", text: /SAMPLE Agent\s+·\s+not opened yet/
    assert_select ".alert-recipients__name", text: /SAMPLE Owner/
    assert_select ".enquiry-alerts .delivery__label", text: "SMS sending"
  end

  test "an agent does not see who else was told" do
    sign_in_as users(:agent)

    get admin_enquiry_url(@enquiry)

    assert_select ".enquiry-alerts", count: 0
  end

  test "an enquiry from before alerts existed says so to the owner" do
    Notification.destroy_all
    sign_in_as users(:owner)

    get admin_enquiry_url(@enquiry)

    assert_select ".enquiry-alerts", text: /No alerts were recorded/
  end

  test "an agent turned away from an enquiry they cannot see does not get its alert marked as read" do
    other = enquiries(:sample_land_enquiry) # on the owner's listing
    alert = Notification.create!(recipient: users(:agent), kind: "new_enquiry", subject: other)
    sign_in_as users(:agent)

    get admin_enquiry_url(other)

    assert_response :not_found
    assert_nil alert.reload.read_at
  end
end
