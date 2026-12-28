module NotificationsHelper
  DELIVERY_OUTCOMES = {
    "pending" => "sending",
    "sent" => "sent",
    "failed" => "failed",
    "skipped" => "not sent"
  }.freeze

  OVERDUE_NOTE = "It has not gone out yet.".freeze
  FAILED_NOTE = "It did not go through.".freeze

  # "Email sent", "SMS not sent". The colour is never the only signal. One that has been pending
  # for much longer than a send takes is called delayed, not sending.
  def delivery_label(delivery)
    outcome = delivery.overdue? ? "delayed" : DELIVERY_OUTCOMES.fetch(delivery.status)

    "#{delivery.channel_label} #{outcome}"
  end

  # Why a delivery did not go. The owner reads the reason as it was saved, which can quote the
  # provider. Everyone else gets a plain line instead, except for "not sent" reasons, which the
  # app wrote itself ("SMS is not set up yet.").
  def delivery_note(delivery)
    return if delivery.sent?

    if Current.user&.owner? || delivery.skipped?
      delivery.detail.presence || (OVERDUE_NOTE if delivery.overdue?)
    elsif delivery.failed?
      FAILED_NOTE
    elsif delivery.overdue?
      OVERDUE_NOTE
    end
  end
end
