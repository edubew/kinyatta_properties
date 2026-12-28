module Notifications
  module Channels
    # Sends the alert as an email through whatever Action Mailer is set up to use.
    class Email
      def initialize(delivery)
        @delivery = delivery
      end

      def call
        raise Skipped, "Email is not set up yet." unless Settings.email_configured?

        notification = @delivery.notification
        message = NotificationsMailer.new_enquiry(notification).deliver_now

        Delivered.new(
          destination: notification.recipient.email_address,
          reference: message["X-Provider-Reference"]&.value.presence
        )
      end
    end
  end
end
