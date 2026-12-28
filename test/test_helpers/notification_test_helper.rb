# Helpers for the alert tests: switch environment variables for a block, swap a method for a block,
# and stand in for the network. Nothing in the test suite talks to Resend or Africa's Talking.
#
# Minitest 6 (the version in Gemfile.lock) no longer ships minitest/mock, so objects are stubbed
# with stub_singleton below instead of Object#stub.
module NotificationTestHelper
  SMS_ENV = {
    "AT_USERNAME" => "leuk-test", "AT_API_KEY" => "test-key",
    "AT_SENDER_ID" => nil, "AT_SANDBOX" => nil
  }.freeze

  NO_SMS_ENV = SMS_ENV.transform_values { nil }.freeze

  def with_env(variables)
    original = variables.keys.index_with { |name| ENV[name] }
    variables.each { |name, value| ENV[name] = value }
    yield
  ensure
    original.each { |name, value| ENV[name] = value }
  end

  # Replaces a method on one object (usually a module or a class) for the length of the block and
  # always puts the original back. The replacement is a callable, or a plain value to return.
  def stub_singleton(object, method_name, replacement)
    owned = object.singleton_methods(false).include?(method_name)
    original = object.method(method_name) if owned
    callable = replacement.respond_to?(:call) ? replacement : ->(*, **) { replacement }

    object.define_singleton_method(method_name) { |*args, **options, &block| callable.call(*args, **options, &block) }
    yield
  ensure
    object.singleton_class.send(:remove_method, method_name) if object.singleton_class.method_defined?(method_name, false)
    object.define_singleton_method(method_name, original) if owned
  end

  # Runs the block with Action Mailer set to another delivery method, then restores both settings.
  def with_mail_delivery(method, raise_errors: ActionMailer::Base.raise_delivery_errors)
    original = [ ActionMailer::Base.delivery_method, ActionMailer::Base.raise_delivery_errors ]
    ActionMailer::Base.delivery_method = method
    ActionMailer::Base.raise_delivery_errors = raise_errors
    yield
  ensure
    ActionMailer::Base.delivery_method, ActionMailer::Base.raise_delivery_errors = original
  end

  # A stand-in for Notifications::Http.post that records each request and answers with a fixed
  # reply, or raises it when given an exception.
  def fake_http(status: 200, body: {}, raises: nil)
    requests = []
    reply = lambda do |url, headers: {}, json: nil, form: nil|
      requests << { url: url, headers: headers, json: json, form: form }
      raise raises if raises

      Notifications::Http::Response.new(status: status, body: body.is_a?(String) ? body : body.to_json)
    end
    [ reply, requests ]
  end

  def sms_reply(status_code: 101, status: "Success", message_id: "ATXid_test1", number: "+254700000001")
    {
      SMSMessageData: {
        Message: "Sent to 1/1 Total Cost: KES 0.8000",
        Recipients: [ { statusCode: status_code, number: number, status: status, cost: "KES 0.8000", messageId: message_id } ]
      }
    }
  end

  # A saved enquiry with an alert for the person, ready to be delivered. Alerts for the
  # enquiry are not created by the enquiry's own callback here because jobs only queue in tests.
  def alert_for(user, enquiry: nil)
    enquiry ||= Enquiry.create!(property: properties(:sample_house), name: "SAMPLE Caller", phone: "0712345678")
    Notification.create!(recipient: user, kind: "new_enquiry", subject: enquiry)
  end
end
