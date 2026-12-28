require "test_helper"

class DeliverNotificationJobTest < ActiveJob::TestCase
  setup do
    @notification = alert_for(users(:owner))
  end

  test "makes the delivery" do
    delivery = @notification.deliveries.create!(channel: "email")

    assert_difference -> { ActionMailer::Base.deliveries.size }, 1 do
      DeliverNotificationJob.perform_now(delivery)
    end

    assert_predicate delivery.reload, :sent?
  end

  test "a temporary problem schedules another try and leaves the delivery pending" do
    delivery = @notification.deliveries.create!(channel: "sms")
    http, = fake_http(status: 503, body: "")

    with_env(SMS_ENV) do
      stub_singleton(Notifications::Http, :post, http) do
        assert_enqueued_with(job: DeliverNotificationJob) do
          DeliverNotificationJob.perform_now(delivery)
        end
      end
    end

    assert_predicate delivery.reload, :pending?
    assert_equal 1, delivery.attempts
  end

  test "a permanent problem is not retried" do
    delivery = @notification.deliveries.create!(channel: "sms")
    http, = fake_http(status: 401, body: "")

    with_env(SMS_ENV) do
      stub_singleton(Notifications::Http, :post, http) do
        assert_no_enqueued_jobs only: DeliverNotificationJob do
          DeliverNotificationJob.perform_now(delivery)
        end
      end
    end

    assert_predicate delivery.reload, :failed?
  end

  test "when the retries run out the delivery is marked failed" do
    delivery = @notification.deliveries.create!(channel: "sms")
    http, = fake_http(status: 503, body: "")
    job = DeliverNotificationJob.new(delivery)

    with_env(SMS_ENV) do
      stub_singleton(Notifications::Http, :post, http) do
        4.times { job.perform_now }
      end
    end

    assert_predicate delivery.reload, :failed?
    assert_equal 4, delivery.attempts
    assert_includes delivery.detail, "Gave up after 4 attempts"
    assert_includes delivery.detail, "503"
  end

  test "a delivery that was already sent is left alone" do
    delivery = @notification.deliveries.create!(channel: "email", status: "sent")

    assert_no_difference -> { ActionMailer::Base.deliveries.size } do
      DeliverNotificationJob.perform_now(delivery)
    end
  end
end
