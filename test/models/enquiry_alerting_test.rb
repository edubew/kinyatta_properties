require "test_helper"

class EnquiryAlertingTest < ActiveSupport::TestCase
  include ActiveJob::TestHelper

  test "saving a new enquiry queues the alert for the team" do
    enquiry = Enquiry.create!(name: "SAMPLE Caller", phone: "0712345678")

    assert_enqueued_jobs 1, only: NotifyOfEnquiryJob
    assert_enqueued_with(job: NotifyOfEnquiryJob, args: [ enquiry ])
  end

  test "an enquiry that does not save queues nothing, and one that does queues one" do
    assert_no_enqueued_jobs only: NotifyOfEnquiryJob do
      Enquiry.create(name: "SAMPLE Caller", phone: "123")
    end

    assert_enqueued_jobs 1, only: NotifyOfEnquiryJob do
      Enquiry.create(name: "SAMPLE Caller", phone: "0712345678")
    end
  end

  test "changing an enquiry later does not alert the team again" do
    enquiry = nil
    assert_enqueued_jobs 1, only: NotifyOfEnquiryJob do
      enquiry = Enquiry.create!(name: "SAMPLE Caller", phone: "0712345678")
    end
    clear_enqueued_jobs

    assert_no_enqueued_jobs only: NotifyOfEnquiryJob do
      enquiry.update!(status: "contacted")
    end
  end

  test "a failure to queue the alert does not lose the enquiry" do
    stub_singleton(NotifyOfEnquiryJob, :perform_later, ->(*) { raise "the queue is down" }) do
      assert_difference "Enquiry.count", 1 do
        Enquiry.create!(name: "SAMPLE Caller", phone: "0712345678")
      end
    end
  end
end
