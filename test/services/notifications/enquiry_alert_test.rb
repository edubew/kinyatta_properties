require "test_helper"

class Notifications::EnquiryAlertTest < ActiveSupport::TestCase
  include ActiveJob::TestHelper

  def enquiry_on(property)
    Enquiry.create!(property: property, name: "SAMPLE Caller", phone: "0712345678")
  end

  def alert(enquiry)
    Notifications::EnquiryAlert.new(enquiry).call
  end

  test "a general enquiry alerts the owner by email and text" do
    enquiry = Enquiry.create!(name: "SAMPLE Caller", phone: "0712345678")

    assert_enqueued_jobs 2, only: DeliverNotificationJob do
      alert(enquiry)
    end

    notification = Notification.sole
    assert_equal users(:owner), notification.recipient
    assert_equal enquiry, notification.subject
    assert_equal %w[email sms], notification.deliveries.order(:channel).pluck(:channel)
    assert notification.deliveries.all?(&:pending?)
  end

  test "an enquiry on a listing also alerts the agent, by email only" do
    enquiry = enquiry_on(properties(:sample_house))

    assert_enqueued_jobs 3, only: DeliverNotificationJob do
      alert(enquiry)
    end

    assert_equal [ users(:agent), users(:owner) ].sort_by(&:id), Notification.all.map(&:recipient).sort_by(&:id)
    assert_equal %w[email], Notification.find_by(recipient: users(:agent)).deliveries.pluck(:channel)
    assert_equal %w[email sms], Notification.find_by(recipient: users(:owner)).deliveries.order(:channel).pluck(:channel)
  end

  test "the owner is alerted once when the listing is their own" do
    alert(enquiry_on(properties(:sample_land)))

    assert_equal [ users(:owner) ], Notification.all.map(&:recipient)
  end

  test "a deactivated agent is not alerted" do
    users(:agent).update!(deactivated_at: Time.current)

    alert(enquiry_on(properties(:sample_house)))

    assert_equal [ users(:owner) ], Notification.all.map(&:recipient)
  end

  test "running it twice does not alert or queue anything twice" do
    enquiry = enquiry_on(properties(:sample_house))
    alert(enquiry)
    clear_enqueued_jobs

    assert_no_difference [ "Notification.count", "NotificationDelivery.count" ] do
      assert_no_enqueued_jobs only: DeliverNotificationJob do
        alert(enquiry)
      end
    end
  end

  test "a run that is retried queues only the deliveries it creates" do
    enquiry = enquiry_on(properties(:sample_land)) # owner only
    owner_alert = Notification.create!(recipient: users(:owner), kind: "new_enquiry", subject: enquiry)
    owner_alert.deliveries.create!(channel: "email") # made by an earlier run that stopped here

    assert_enqueued_jobs 1, only: DeliverNotificationJob do
      alert(enquiry)
    end

    assert_equal %w[email sms], owner_alert.deliveries.order(:channel).pluck(:channel)
  end
end
