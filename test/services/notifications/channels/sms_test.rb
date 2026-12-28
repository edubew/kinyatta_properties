require "test_helper"

class Notifications::Channels::SmsTest < ActiveSupport::TestCase
  setup do
    @notification = alert_for(users(:owner))
    @delivery = @notification.deliveries.create!(channel: "sms")
  end

  def send_text(**reply)
    outcome = nil
    http, requests = fake_http(**reply)

    with_env(SMS_ENV) do
      stub_singleton(Notifications::Http, :post, http) do
        outcome = Notifications::Channels::Sms.new(@delivery).call
      end
    end

    [ outcome, requests ]
  end

  test "sends the text to the person's number and returns the provider's reference" do
    outcome, requests = send_text(status: 201, body: sms_reply)

    assert_equal "+254700000001", outcome.destination
    assert_equal "ATXid_test1", outcome.reference

    request = requests.sole
    assert_equal Notifications::Channels::Sms::ENDPOINT, request[:url]
    assert_equal "test-key", request[:headers]["apiKey"]
    assert_equal "leuk-test", request[:form]["username"]
    assert_equal "+254700000001", request[:form]["to"]
    assert_includes request[:form]["message"], "SAMPLE Caller"
    assert_includes request[:form]["message"], Notifications.enquiry_url(@notification.subject)
    assert_not request[:form].key?("from")
  end

  test "uses the sandbox when asked to" do
    http, requests = fake_http(status: 201, body: sms_reply)

    with_env(SMS_ENV.merge("AT_SANDBOX" => "true")) do
      stub_singleton(Notifications::Http, :post, http) { Notifications::Channels::Sms.new(@delivery).call }
    end

    assert_equal Notifications::Channels::Sms::SANDBOX_ENDPOINT, requests.sole[:url]
  end

  test "sends from the sender name when one is set" do
    http, requests = fake_http(status: 201, body: sms_reply)

    with_env(SMS_ENV.merge("AT_SENDER_ID" => "LEUK")) do
      stub_singleton(Notifications::Http, :post, http) { Notifications::Channels::Sms.new(@delivery).call }
    end

    assert_equal "LEUK", requests.sole[:form]["from"]
  end

  test "is skipped when the provider is not set up" do
    error = nil

    with_env(NO_SMS_ENV) do
      error = assert_raises(Notifications::Skipped) { Notifications::Channels::Sms.new(@delivery).call }
    end

    assert_equal "SMS is not set up yet.", error.message
  end

  test "is skipped when the person has no number we can text" do
    users(:owner).update_column(:phone, "12345")

    error = assert_raises(Notifications::Skipped) { send_text(status: 201, body: sms_reply) }

    assert_includes error.message, "SAMPLE Owner"
  end

  test "a number the provider refuses is a permanent failure" do
    reply = sms_reply(status_code: 403, status: "InvalidPhoneNumber")

    error = assert_raises(Notifications::PermanentError) { send_text(status: 201, body: reply) }

    assert_includes error.message, "InvalidPhoneNumber"
  end

  test "insufficient balance is a permanent failure" do
    reply = sms_reply(status_code: 405, status: "InsufficientBalance")

    assert_raises(Notifications::PermanentError) { send_text(status: 201, body: reply) }
  end

  test "a gateway problem on their side is worth trying again" do
    reply = sms_reply(status_code: 500, status: "InternalServerError")

    assert_raises(Notifications::TemporaryError) { send_text(status: 201, body: reply) }
  end

  test "a request refused with no recipients reports the reason" do
    reply = { SMSMessageData: { Message: "InvalidSenderId", Recipients: [] } }

    error = assert_raises(Notifications::PermanentError) { send_text(status: 201, body: reply) }

    assert_includes error.message, "InvalidSenderId"
  end

  test "a wrong API key is a permanent failure" do
    assert_raises(Notifications::PermanentError) { send_text(status: 401, body: "Authentication failed") }
  end

  test "a rate limit or server error is worth trying again" do
    [ 429, 500, 503 ].each do |status|
      assert_raises(Notifications::TemporaryError, "status #{status}") { send_text(status: status, body: "") }
    end
  end

  test "a request the provider rejects as malformed is a permanent failure" do
    assert_raises(Notifications::PermanentError) { send_text(status: 400, body: "bad request") }
  end

  test "a network failure is worth trying again" do
    assert_raises(Notifications::TemporaryError) do
      send_text(raises: Notifications::Http::NetworkError.new("timed out"))
    end
  end
end
