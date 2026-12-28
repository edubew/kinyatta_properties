# One job per delivery, so a text that fails is retried without sending the email again.
class DeliverNotificationJob < ApplicationJob
  queue_as :default

  discard_on ActiveJob::DeserializationError

  retry_on Notifications::TemporaryError, wait: :polynomially_longer, attempts: 4 do |job, error|
    job.arguments.first.give_up!(error)
  end

  def perform(delivery)
    delivery.deliver!
  end
end
