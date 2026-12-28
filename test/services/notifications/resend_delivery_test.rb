require "test_helper"

class Notifications::ResendDeliveryTest < ActiveSupport::TestCase
  setup do
    notification = alert_for(users(:owner))
    with_env("MAIL_FROM" => nil) { @mail = NotificationsMailer.new_enquiry(notification).message }
  end

  def deliver(**reply)
    http, requests = fake_http(**reply)

    with_env("RESEND_API_KEY" => "re_test", "MAIL_FROM" => nil) do
      stub_singleton(Notifications::Http, :post, http) { Notifications::ResendDelivery.new.deliver!(@mail) }
    end

    requests
  end

  test "posts the email to Resend with the key" do
    request = deliver(body: { id: "re_123" }).sole

    assert_equal "https://api.resend.com/emails", request[:url]
    assert_equal "Bearer re_test", request[:headers]["Authorization"]
    assert_equal [ users(:owner).email_address ], request[:json][:to]
    assert_equal @mail.subject, request[:json][:subject]
    assert_equal "from@example.com", request[:json][:from]
    assert_includes request[:json][:html], "SAMPLE Caller"
    assert_includes request[:json][:text], "0712345678"
  end

  test "keeps Resend's id on the message so it can be logged" do
    deliver(body: { id: "re_123" })

    assert_equal "re_123", @mail["X-Provider-Reference"].value
  end

  test "an email Resend refuses is a permanent failure with their reason" do
    error = assert_raises(Notifications::PermanentError) do
      deliver(status: 422, body: { statusCode: 422, name: "validation_error", message: "Invalid `from` field" })
    end

    assert_includes error.message, "Invalid `from` field"
  end

  test "a rate limit or server error is worth trying again" do
    [ 429, 500, 503 ].each do |status|
      assert_raises(Notifications::TemporaryError, "status #{status}") { deliver(status: status, body: "") }
    end
  end

  test "a network failure is worth trying again" do
    assert_raises(Notifications::TemporaryError) do
      deliver(raises: Notifications::Http::NetworkError.new("timed out"))
    end
  end

  test "refuses to send without a key" do
    with_env("RESEND_API_KEY" => nil) do
      assert_raises(Notifications::PermanentError) { Notifications::ResendDelivery.new.deliver!(@mail) }
    end
  end

  test "is registered as an Action Mailer delivery method" do
    assert_equal Notifications::ResendDelivery, ActionMailer::Base.delivery_methods[:resend]
  end
end
