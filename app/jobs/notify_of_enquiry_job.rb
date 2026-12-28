# Runs after an enquiry is saved, so the person filling in the form never waits on it.
class NotifyOfEnquiryJob < ApplicationJob
  queue_as :default

  # Running the alert twice is safe (see Notifications::EnquiryAlert), so any hiccup is retried.
  # Declared first because the handler declared last is the one that gets the first look.
  retry_on StandardError, wait: :polynomially_longer, attempts: 4
  discard_on ActiveJob::DeserializationError

  def perform(enquiry)
    Notifications::EnquiryAlert.new(enquiry).call

    # Free hosting restarts the app now and then and the queue lives in memory, so an alert can be
    # left half sent. A new enquiry is a good moment to pick those up.
    Rails.error.handle { NotificationDelivery.requeue_overdue }
  end
end
