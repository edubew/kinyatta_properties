require "test_helper"

class NotificationDeliveryTest < ActiveSupport::TestCase
  include ActiveJob::TestHelper

  # Stands in for a channel that always manages to send.
  StubChannel = Struct.new(:outcome) do
    def call
      outcome
    end
  end

  setup do
    @notification = alert_for(users(:owner))
  end

  def deliver_sms(**reply)
    delivery = @notification.deliveries.find_or_create_by!(channel: "sms")
    http, = fake_http(**reply)

    with_env(SMS_ENV) do
      stub_singleton(Notifications::Http, :post, http) { delivery.deliver! }
    end

    delivery.reload
  end

  test "has one delivery per channel and only known channels" do
    @notification.deliveries.create!(channel: "email")

    assert_not @notification.deliveries.build(channel: "email").valid?
    assert_not @notification.deliveries.build(channel: "carrier_pigeon").valid?
    assert_predicate @notification.deliveries.build(channel: "sms"), :valid?
  end

  test "starts pending" do
    delivery = @notification.deliveries.create!(channel: "email")

    assert_predicate delivery, :pending?
    assert_equal 0, delivery.attempts
    assert_equal "Email", delivery.channel_label
  end

  test "an email that goes out is recorded as sent" do
    delivery = @notification.deliveries.create!(channel: "email")

    assert_difference -> { ActionMailer::Base.deliveries.size }, 1 do
      delivery.deliver!
    end

    assert_predicate delivery.reload, :sent?
    assert_equal users(:owner).email_address, delivery.destination
    assert_equal 1, delivery.attempts
    assert_not_nil delivery.sent_at
  end

  test "a text that goes out records the number and the provider's reference" do
    delivery = deliver_sms(status: 201, body: sms_reply)

    assert_predicate delivery, :sent?
    assert_equal "+254700000001", delivery.destination
    assert_equal "ATXid_test1", delivery.provider_reference
  end

  test "a channel that is not set up is skipped with the reason" do
    delivery = @notification.deliveries.create!(channel: "sms")

    with_env(NO_SMS_ENV) { delivery.deliver! }

    assert_predicate delivery.reload, :skipped?
    assert_equal "SMS is not set up yet.", delivery.detail
  end

  test "a refusal ends as failed with the reason" do
    delivery = deliver_sms(status: 201, body: sms_reply(status_code: 403, status: "InvalidPhoneNumber"))

    assert_predicate delivery, :failed?
    assert_includes delivery.detail, "InvalidPhoneNumber"
    assert_equal 1, delivery.attempts
  end

  test "a temporary problem is recorded, stays pending and is raised so the job retries" do
    delivery = @notification.deliveries.create!(channel: "sms")
    http, = fake_http(raises: Notifications::Http::NetworkError.new("timed out"))

    with_env(SMS_ENV) do
      stub_singleton(Notifications::Http, :post, http) do
        assert_raises(Notifications::TemporaryError) { delivery.deliver! }
      end
    end

    assert_predicate delivery.reload, :pending?
    assert_equal 1, delivery.attempts
    assert_includes delivery.detail, "timed out"
    assert_nil delivery.claimed_at, "the hold is released so the retry can take it"
  end

  test "a retry after a temporary problem is counted as another attempt" do
    delivery = @notification.deliveries.create!(channel: "sms")
    http, = fake_http(raises: Notifications::Http::NetworkError.new("timed out"))

    with_env(SMS_ENV) do
      stub_singleton(Notifications::Http, :post, http) do
        2.times { assert_raises(Notifications::TemporaryError) { delivery.reload.deliver! } }
      end
    end

    assert_equal 2, delivery.reload.attempts
  end

  test "an unexpected error ends the delivery as failed instead of leaving it pending" do
    delivery = @notification.deliveries.create!(channel: "email")
    reported = []
    subscriber = Class.new { define_method(:report) { |error, **| reported << error } }.new

    Rails.error.subscribe(subscriber)
    begin
      stub_singleton(Notifications::Channels::Email, :new, ->(_delivery) { raise "something nobody planned for" }) do
        delivery.deliver!
      end
    ensure
      Rails.error.unsubscribe(subscriber)
    end

    assert_predicate delivery.reload, :failed?
    assert_includes delivery.detail, "RuntimeError"
    assert_equal [ "something nobody planned for" ], reported.map(&:message)
  end

  test "a second worker that arrives while a send is in flight does not send it again" do
    delivery = @notification.deliveries.create!(channel: "email")
    sends = 0
    in_flight = lambda do |_delivery|
      sends += 1
      NotificationDelivery.find(delivery.id).deliver! # the other worker, mid-send
      StubChannel.new(Notifications::Delivered.new(destination: "owner@example.com", reference: nil))
    end

    stub_singleton(Notifications::Channels::Email, :new, in_flight) { delivery.deliver! }

    assert_equal 1, sends
    assert_predicate delivery.reload, :sent?
    assert_equal 1, delivery.attempts
  end

  test "a worker holding an out-of-date copy of a finished delivery sends nothing" do
    delivery = @notification.deliveries.create!(channel: "email")
    out_of_date = NotificationDelivery.find(delivery.id)
    delivery.deliver!

    assert_no_difference -> { ActionMailer::Base.deliveries.size } do
      out_of_date.deliver!
    end
  end

  test "a hold left by a worker that died runs out" do
    delivery = @notification.deliveries.create!(channel: "email", claimed_at: 1.minute.ago)

    assert_no_difference -> { ActionMailer::Base.deliveries.size } do
      delivery.deliver!
    end
    assert_predicate delivery.reload, :pending?

    delivery.update!(claimed_at: (NotificationDelivery::CLAIM_TIMEOUT + 1.minute).ago)

    assert_difference -> { ActionMailer::Base.deliveries.size }, 1 do
      delivery.deliver!
    end
    assert_predicate delivery.reload, :sent?
  end

  test "someone who has been deactivated is not contacted" do
    notification = alert_for(users(:agent))
    delivery = notification.deliveries.create!(channel: "email")
    users(:agent).update!(deactivated_at: Time.current)

    assert_no_difference -> { ActionMailer::Base.deliveries.size } do
      delivery.deliver!
    end

    assert_predicate delivery.reload, :skipped?
    assert_includes delivery.detail, "no longer active"
  end

  test "giving up marks it failed and says how many tries were made" do
    delivery = @notification.deliveries.create!(channel: "sms", attempts: 4)

    delivery.give_up!(Notifications::TemporaryError.new("Africa's Talking answered 503."))

    assert_predicate delivery.reload, :failed?
    assert_includes delivery.detail, "Gave up after 4 attempts"
    assert_includes delivery.detail, "503"
  end

  test "a delivery that already finished is not sent again" do
    delivery = @notification.deliveries.create!(channel: "email")
    delivery.deliver!

    assert_no_difference -> { ActionMailer::Base.deliveries.size } do
      delivery.deliver!
    end
  end

  test "holds back deliveries beyond the hourly limit, never the first ones" do
    other = alert_for(users(:owner))
    first = @notification.deliveries.create!(channel: "email")
    second = other.deliveries.create!(channel: "email")

    stub_singleton(Notifications::Settings, :hourly_limit, 1) do
      first.deliver!
      second.deliver!
    end

    assert_predicate first.reload, :sent?
    assert_predicate second.reload, :skipped?
    assert_includes second.detail, "Hourly limit"
  end

  test "the hourly limit is counted per person" do
    other = alert_for(users(:agent))
    first = @notification.deliveries.create!(channel: "email")
    second = other.deliveries.create!(channel: "email")

    stub_singleton(Notifications::Settings, :hourly_limit, 1) do
      first.deliver!
      second.deliver!
    end

    assert_predicate first.reload, :sent?
    assert_predicate second.reload, :sent?
  end

  test "only recent emails that were sent or are on their way count towards the limit" do
    owner_email = ->(**attributes) { alert_for(users(:owner)).deliveries.create!(channel: "email", **attributes) }
    owner_email.call(status: "sent", created_at: 2.hours.ago)
    owner_email.call(status: "failed")
    owner_email.call(status: "skipped")
    alert_for(users(:owner)).deliveries.create!(channel: "sms") # another channel
    delivery = @notification.deliveries.create!(channel: "email")

    stub_singleton(Notifications::Settings, :hourly_limit, 1) { delivery.deliver! }

    assert_predicate delivery.reload, :sent?
  end

  test "a delivery that is still pending after ten minutes is overdue" do
    fresh = @notification.deliveries.create!(channel: "email")
    old = alert_for(users(:owner)).deliveries.create!(channel: "email", created_at: 11.minutes.ago)
    finished = alert_for(users(:owner)).deliveries.create!(channel: "email", status: "sent", created_at: 1.hour.ago)

    assert_not fresh.overdue?
    assert old.overdue?
    assert_not finished.overdue?
    assert_equal [ old ], NotificationDelivery.overdue.to_a
  end

  test "requeue_overdue queues recent leftovers and closes ones too old to send" do
    fresh = @notification.deliveries.create!(channel: "email")
    leftover = alert_for(users(:owner)).deliveries.create!(channel: "email", created_at: 30.minutes.ago)
    ancient = alert_for(users(:owner)).deliveries.create!(channel: "sms", created_at: 2.days.ago)
    finished = alert_for(users(:owner)).deliveries.create!(channel: "email", status: "sent", created_at: 1.hour.ago)
    queued = nil

    assert_enqueued_jobs 1, only: DeliverNotificationJob do
      assert_enqueued_with(job: DeliverNotificationJob, args: [ leftover ]) do
        queued = NotificationDelivery.requeue_overdue
      end
    end

    assert_equal 1, queued
    assert_predicate fresh.reload, :pending?
    assert_predicate leftover.reload, :pending?
    assert_predicate finished.reload, :sent?
    assert_predicate ancient.reload, :failed?
    assert_includes ancient.detail, "interrupted"
  end

  test "trouble with the database leaves the delivery pending for another try" do
    delivery = @notification.deliveries.create!(channel: "email")

    stub_singleton(delivery, :claim_attempt, -> { raise ActiveRecord::ConnectionTimeoutError, "the pool is full" }) do
      assert_raises(ActiveRecord::ConnectionTimeoutError) { delivery.deliver! }
    end

    assert_predicate delivery.reload, :pending?
    assert_nil delivery.detail
  end

  test "a worker told to skip cannot overwrite a delivery another worker sent" do
    delivery = @notification.deliveries.create!(channel: "email")
    out_of_date = NotificationDelivery.find(delivery.id)
    delivery.deliver!

    stub_singleton(Notifications::Settings, :hourly_limit, 0) { out_of_date.deliver! }

    assert_predicate delivery.reload, :sent?
  end
end
