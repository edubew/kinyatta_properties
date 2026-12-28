require "test_helper"

# From the public form to the owner's phone, with the network stood in for.
class EnquiryAlertsTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  GENERAL_ENQUIRY = {
    name: "SAMPLE Web Visitor", phone: "0712345678", email: "visitor@example.com",
    message: "Do you cover Kilimani?"
  }.freeze

  def send_while_working(&request)
    http, requests = fake_http(status: 201, body: sms_reply)

    with_env(SMS_ENV) do
      stub_singleton(Notifications::Http, :post, http) do
        perform_enqueued_jobs(&request)
      end
    end

    requests
  end

  test "a general enquiry alerts the owner in the app, by email and by text" do
    texts = send_while_working { post general_enquiries_url, params: { enquiry: GENERAL_ENQUIRY } }

    notification = Notification.sole
    assert_equal users(:owner), notification.recipient
    assert notification.deliveries.all?(&:sent?), notification.deliveries.map { |d| [ d.channel, d.status, d.detail ] }.inspect

    email = ActionMailer::Base.deliveries.last
    assert_equal [ users(:owner).email_address ], email.to
    assert_includes email.subject, "SAMPLE Web Visitor"

    text = texts.sole
    assert_equal "+254700000001", text[:form]["to"]
    assert_includes text[:form]["message"], "SAMPLE Web Visitor"
    assert_not_includes text[:form]["message"], "Kilimani"
  end

  test "an enquiry on a listing also alerts that listing's agent, by email only" do
    texts = send_while_working do
      post property_enquiries_url(properties(:sample_house)), params: { enquiry: GENERAL_ENQUIRY }
    end

    assert_equal [ users(:agent), users(:owner) ].map(&:id).sort, Notification.pluck(:recipient_id).sort
    assert_equal 1, texts.size
    assert_equal [ users(:owner).email_address, users(:agent).email_address ].sort,
      ActionMailer::Base.deliveries.last(2).flat_map(&:to).sort
  end

  test "the assistant's questions raise the same alerts" do
    send_while_working do
      post property_assistant_submit_url,
        params: {
          flow: "question", name: "SAMPLE Assistant User", phone: "0712345678",
          email: "assistant@example.com", message: "Hello?"
        },
        as: :json
    end

    assert_equal users(:owner), Notification.sole.recipient
  end

  test "an enquiry that is not valid raises no alert" do
    assert_no_difference [ "Enquiry.count", "Notification.count" ] do
      send_while_working { post general_enquiries_url, params: { enquiry: GENERAL_ENQUIRY.merge(phone: "123") } }
    end

    assert_no_enqueued_jobs only: [ NotifyOfEnquiryJob, DeliverNotificationJob ]
    assert_empty ActionMailer::Base.deliveries.select { |mail| mail.subject.to_s.include?("New enquiry") }
  end

  test "the visitor is not affected when alerts cannot be queued" do
    stub_singleton(NotifyOfEnquiryJob, :perform_later, ->(*) { raise "the queue is down" }) do
      assert_difference "Enquiry.count", 1 do
        post general_enquiries_url, params: { enquiry: GENERAL_ENQUIRY }
      end
    end

    assert_redirected_to contact_url
  end

  test "a failing text does not stop the email or the in-app alert" do
    http, = fake_http(status: 401, body: "")

    with_env(SMS_ENV) do
      stub_singleton(Notifications::Http, :post, http) do
        perform_enqueued_jobs { post general_enquiries_url, params: { enquiry: GENERAL_ENQUIRY } }
      end
    end

    deliveries = Notification.sole.deliveries.index_by(&:channel)
    assert_predicate deliveries["email"], :sent?
    assert_predicate deliveries["sms"], :failed?
  end
end
