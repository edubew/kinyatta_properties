# Alerts for the team. A Notification is the in-app alert for one person; it has one
# NotificationDelivery per outside channel (email, SMS) so the outcome of each is on record.
# The pieces live in app/services/notifications/.
module Notifications
  # The name people see at the start of a text message.
  BRAND = "LEUK".freeze

  class Error < StandardError; end

  # Worth trying again soon: a timeout, a rate limit, the provider having a bad minute.
  class TemporaryError < Error; end

  # Trying again will not help: a number the provider rejects, a key that is wrong.
  class PermanentError < Error; end

  # Nothing was tried: the channel is not set up, or the person has nothing we can use for it.
  class Skipped < Error; end

  # What a channel reports back when it got the message to the provider.
  Delivered = Data.define(:destination, :reference)

  # Absolute link to an enquiry for emails and texts, built outside a request, so it needs the
  # host the app is served from (APP_HOST in production, see config/environments/production.rb).
  def self.enquiry_url(enquiry)
    Rails.application.routes.url_helpers.admin_enquiry_url(
      enquiry, **Rails.application.config.action_mailer.default_url_options
    )
  end
end
