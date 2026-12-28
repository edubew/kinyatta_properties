module Notifications
  module Channels
    # Sends the alert as a text through Africa's Talking. Needs AT_USERNAME and AT_API_KEY.
    # AT_SENDER_ID is optional (a registered sender name); AT_SANDBOX=true uses their test
    # environment, where nothing is delivered to a real phone.
    class Sms
      ENDPOINT = "https://api.africastalking.com/version1/messaging".freeze
      SANDBOX_ENDPOINT = "https://api.sandbox.africastalking.com/version1/messaging".freeze

      # Per-number status codes that mean the message was taken (processed, sent, queued).
      ACCEPTED = [ 100, 101, 102 ].freeze
      # The provider's own trouble: worth another try. Every other code is a refusal.
      TRY_AGAIN = [ 500, 501 ].freeze

      def initialize(delivery)
        @delivery = delivery
      end

      def call
        raise Skipped, "SMS is not set up yet." unless Settings.sms_configured?

        recipient = @delivery.notification.recipient
        number = PhoneNumber.e164(recipient.phone) or
          raise Skipped, "#{recipient.name} has no phone number we can text."

        response = Http.post(endpoint, headers: headers, form: form(number))
        interpret(response, number)
      rescue Http::NetworkError => error
        raise TemporaryError, "Could not reach Africa's Talking. #{error.message}"
      end

      private

      def endpoint
        ENV["AT_SANDBOX"] == "true" ? SANDBOX_ENDPOINT : ENDPOINT
      end

      def headers
        { "apiKey" => ENV.fetch("AT_API_KEY"), "Accept" => "application/json" }
      end

      def form(number)
        text = Notifications::EnquiryText.new(@delivery.notification.subject)
          .sms(url: Notifications.enquiry_url(@delivery.notification.subject))

        { "username" => ENV.fetch("AT_USERNAME"), "to" => number, "message" => text,
          "from" => ENV["AT_SENDER_ID"].presence }.compact
      end

      def interpret(response, number)
        case response.status
        when 200..299 then read_recipient(response, number)
        when 429, 500..599
          raise TemporaryError, "Africa's Talking answered #{response.status}."
        when 401, 403
          raise PermanentError, "Africa's Talking rejected the username or API key (#{response.status})."
        else
          raise PermanentError, "Africa's Talking refused the request (#{response.status}): #{snippet(response)}"
        end
      end

      # A 201 only means the request was understood. Whether the number was accepted is in the
      # per-recipient status, and a request-level problem comes back with no recipients at all.
      def read_recipient(response, number)
        data = response.json["SMSMessageData"]
        recipient = Array(data && data["Recipients"]).first

        if recipient.nil?
          raise PermanentError, "Africa's Talking did not accept the text: #{data && data["Message"] || snippet(response)}"
        end

        code = recipient["statusCode"].to_i
        return Delivered.new(destination: number, reference: recipient["messageId"].presence) if ACCEPTED.include?(code)

        message = "Africa's Talking said #{recipient["status"].presence || "status #{code}"}."
        raise TemporaryError, message if TRY_AGAIN.include?(code)

        raise PermanentError, message
      end

      def snippet(response)
        response.body.to_s.squish.truncate(200)
      end
    end
  end
end
