require "test_helper"

class Admin::NotificationsControllerTest < ActionDispatch::IntegrationTest
  setup do
    # One enquiry on the agent's listing (owner and agent are told) and one on the owner's (owner only).
    Notifications::EnquiryAlert.new(enquiries(:sample_enquiry)).call
    Notifications::EnquiryAlert.new(enquiries(:sample_land_enquiry)).call
  end

  test "a visitor who is not signed in is sent to the login page" do
    get admin_notifications_url
    assert_redirected_to new_session_url

    patch mark_all_read_admin_notifications_url
    assert_redirected_to new_session_url
  end

  test "the owner sees every alert addressed to them" do
    sign_in_as users(:owner)

    get admin_notifications_url

    assert_response :success
    assert_select ".notification", count: 2
    assert_select ".notification__headline", text: "New enquiry from SAMPLE Buyer"
    assert_select ".notification__headline", text: "New enquiry from SAMPLE Plot Buyer"
    assert_select ".notification__link[href=?]", admin_enquiry_path(enquiries(:sample_enquiry))
  end

  test "an agent sees only the alerts about their own listings" do
    sign_in_as users(:agent)

    get admin_notifications_url

    assert_response :success
    assert_select ".notification", count: 1
    assert_select ".notification__headline", text: "New enquiry from SAMPLE Buyer"
    assert_no_match "SAMPLE Plot Buyer", response.body
  end

  test "an agent loses sight of an alert when the listing moves to someone else" do
    properties(:sample_house).update!(agent: users(:owner))
    sign_in_as users(:agent)

    get admin_notifications_url

    assert_select ".notification", count: 0
    assert_select ".admin-empty-state", text: /No notifications yet/
  end

  test "unread alerts are marked and counted" do
    sign_in_as users(:owner)

    get admin_notifications_url

    assert_select ".notification.is-unread", count: 2
    assert_select ".notification__state", text: "Unread.", count: 2
    assert_select ".admin-page__intro", text: /2 alerts you have not opened yet/
  end

  test "shows whether each email and text went out" do
    sign_in_as users(:owner)

    get admin_notifications_url

    assert_select ".delivery__label", text: "Email sending", minimum: 1
    assert_select ".delivery__label", text: "SMS sending", minimum: 1
  end

  test "a failed delivery shows the reason" do
    delivery = Notification.find_by(recipient: users(:owner), subject: enquiries(:sample_enquiry)).deliveries.find_by(channel: "sms")
    delivery.update!(status: "failed", detail: "Africa's Talking said InvalidPhoneNumber.")
    sign_in_as users(:owner)

    get admin_notifications_url

    assert_select ".delivery--failed .delivery__label", text: "SMS failed"
    assert_select ".delivery__note", text: /InvalidPhoneNumber/
  end

  test "an agent is told a delivery failed but not what the provider said" do
    delivery = Notification.find_by(recipient: users(:agent), subject: enquiries(:sample_enquiry)).deliveries.find_by(channel: "email")
    delivery.update!(status: "failed", detail: "Resend refused the email (422): Invalid `from` field")
    sign_in_as users(:agent)

    get admin_notifications_url

    assert_select ".delivery--failed .delivery__label", text: "Email failed"
    assert_select ".delivery__note", text: "It did not go through."
    assert_no_match "Resend refused", response.body
  end

  test "a delivery stuck for a while is shown as delayed, not sending" do
    delivery = Notification.find_by(recipient: users(:owner), subject: enquiries(:sample_enquiry)).deliveries.find_by(channel: "sms")
    delivery.update!(created_at: 30.minutes.ago)
    sign_in_as users(:owner)

    get admin_notifications_url

    assert_select ".delivery--pending .delivery__label", text: "SMS delayed"
    assert_select ".delivery__note", text: "It has not gone out yet."
  end

  test "a delivery that was skipped explains why, to an agent too" do
    delivery = Notification.find_by(recipient: users(:agent), subject: enquiries(:sample_enquiry)).deliveries.find_by(channel: "email")
    delivery.update!(status: "skipped", detail: "Email is not set up yet.")
    sign_in_as users(:agent)

    get admin_notifications_url

    assert_select ".delivery__note", text: "Email is not set up yet."
  end

  test "mark all as read clears the person's alerts and nobody else's" do
    sign_in_as users(:agent)

    patch mark_all_read_admin_notifications_url

    assert_redirected_to admin_notifications_url
    assert_equal 0, Notification.where(recipient: users(:agent)).unread.count
    assert_equal 2, Notification.where(recipient: users(:owner)).unread.count

    follow_redirect!
    assert_select ".notification.is-unread", count: 0
    assert_select ".admin-page__intro", text: /all caught up/
    assert_select "form[action=?]", mark_all_read_admin_notifications_path, count: 0
  end

  test "the owner sees which channels are set up, an agent does not" do
    with_env(NO_SMS_ENV) do
      sign_in_as users(:owner)
      get admin_notifications_url

      assert_select ".notification-channels"
      assert_select ".channel-list__item", text: /In the app\s+Always on/
      assert_select ".channel-list__item", text: /Email\s+Ready/
      assert_select ".channel-list__item", text: /SMS\s+Not set up yet/

      sign_in_as users(:agent)
      get admin_notifications_url

      assert_select ".notification-channels", count: 0
    end
  end

  test "the channel strip shows SMS as ready once it is set up" do
    with_env(SMS_ENV) do
      sign_in_as users(:owner)
      get admin_notifications_url

      assert_select ".channel-list__item", text: /SMS\s+Ready/
    end
  end

  test "everyone's navigation links to the feed" do
    [ users(:owner), users(:agent) ].each do |user|
      sign_in_as user
      get admin_root_url

      assert_select ".admin-nav a[href=?]", admin_notifications_path, text: /Notifications/
    end
  end

  test "an empty feed says so" do
    Notification.destroy_all
    sign_in_as users(:owner)

    get admin_notifications_url

    assert_select ".admin-empty-state", text: /No notifications yet/
  end
end
