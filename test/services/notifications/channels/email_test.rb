require "test_helper"

class Notifications::Channels::EmailTest < ActiveSupport::TestCase
  setup do
    @notification = alert_for(users(:owner))
    @delivery = @notification.deliveries.create!(channel: "email")
  end

  test "sends the email to the person and reports where it went" do
    outcome = nil

    assert_difference -> { ActionMailer::Base.deliveries.size }, 1 do
      outcome = Notifications::Channels::Email.new(@delivery).call
    end

    message = ActionMailer::Base.deliveries.last
    assert_equal [ users(:owner).email_address ], message.to
    assert_equal users(:owner).email_address, outcome.destination
    assert_nil outcome.reference
  end

  test "is skipped when no way of sending mail is set up" do
    with_mail_delivery(:smtp) do
      assert_no_difference -> { ActionMailer::Base.deliveries.size } do
        error = assert_raises(Notifications::Skipped) { Notifications::Channels::Email.new(@delivery).call }

        assert_equal "Email is not set up yet.", error.message
      end
    end
  end

  test "is skipped when Resend is the method but no sender address is set" do
    with_mail_delivery(:resend) do
      with_env("MAIL_FROM" => nil) do
        error = assert_raises(Notifications::Skipped) { Notifications::Channels::Email.new(@delivery).call }

        assert_equal "Email is not set up yet.", error.message
      end
    end
  end

  test "goes out through Resend when that is how mail is sent" do
    http, requests = fake_http(body: { id: "re_999" })
    outcome = nil

    with_mail_delivery(:resend, raise_errors: true) do
      with_env("RESEND_API_KEY" => "re_test", "MAIL_FROM" => "LEUK Properties <alerts@leuk.example>") do
        stub_singleton(Notifications::Http, :post, http) do
          outcome = Notifications::Channels::Email.new(@delivery).call
        end
      end
    end

    request = requests.sole
    assert_match(/\ALEUK Properties"? <alerts@leuk\.example>\z/, request[:json][:from]) # quoted or not, Resend takes both
    assert_equal [ users(:owner).email_address ], request[:json][:to]
    assert_equal "re_999", outcome.reference
  end

  test "an email Resend cannot take is raised, so the delivery can be retried or marked failed" do
    http, = fake_http(status: 503, body: "")

    with_mail_delivery(:resend, raise_errors: true) do
      with_env("RESEND_API_KEY" => "re_test", "MAIL_FROM" => "LEUK Properties <alerts@leuk.example>") do
        stub_singleton(Notifications::Http, :post, http) do
          assert_raises(Notifications::TemporaryError) { Notifications::Channels::Email.new(@delivery).call }
        end
      end
    end
  end
end
