require "test_helper"

class NotifyOfEnquiryJobTest < ActiveJob::TestCase
  test "alerts the team about the enquiry" do
    enquiry = enquiries(:sample_enquiry)

    assert_difference "Notification.count", 2 do
      NotifyOfEnquiryJob.perform_now(enquiry)
    end

    assert_equal [ users(:agent), users(:owner) ].map(&:id).sort, Notification.pluck(:recipient_id).sort
  end

  test "a hiccup while alerting is retried instead of losing the alert" do
    stub_singleton(Notifications::EnquiryAlert, :new, ->(_enquiry) { raise "the database blinked" }) do
      assert_enqueued_with(job: NotifyOfEnquiryJob) do
        NotifyOfEnquiryJob.perform_now(enquiries(:sample_enquiry))
      end
    end
  end

  test "picks up deliveries an earlier run left pending" do
    leftover = alert_for(users(:owner)).deliveries.create!(channel: "email", created_at: 30.minutes.ago)

    assert_enqueued_with(job: DeliverNotificationJob, args: [ leftover ]) do
      NotifyOfEnquiryJob.perform_now(enquiries(:sample_enquiry))
    end
  end

  test "an enquiry that has since been deleted is dropped quietly" do
    enquiry = Enquiry.create!(name: "SAMPLE Caller", phone: "0712345678")
    data = NotifyOfEnquiryJob.new(enquiry).serialize
    enquiry.destroy!
    clear_enqueued_jobs

    assert_no_enqueued_jobs only: NotifyOfEnquiryJob do # not retried either
      ActiveJob::Base.execute(data)
    end
    assert_equal 0, Notification.count
  end
end
