# One attempt to reach someone about a notification by one outside channel. It starts pending
# and ends sent, failed (with the reason) or skipped (not set up, no number, over the hourly
# cap). The row is the record of what happened; nothing about it is shown to the public.
class NotificationDelivery < ApplicationRecord
  CHANNELS = Notifications::Settings::CHANNEL_LABELS.keys.freeze

  # A delivery still pending after this long was probably cut off (the app restarted mid-retry).
  # A normal one, retries included, is over in a couple of minutes.
  OVERDUE_AFTER = 10.minutes

  # How long a worker may hold a delivery while it makes the attempt. Longer than any send can
  # take (the HTTP timeouts add up to well under a minute); if the worker dies the hold runs out.
  CLAIM_TIMEOUT = 2.minutes

  # Trouble reaching the database says nothing about the alert itself, so it is not recorded
  # against it. The delivery stays pending and is picked up again (see requeue_overdue).
  DATABASE_TROUBLE = [
    ActiveRecord::ConnectionNotEstablished, ActiveRecord::ConnectionTimeoutError,
    ActiveRecord::Deadlocked, ActiveRecord::LockWaitTimeout
  ].freeze

  # An alert this old is no use as a text message any more, so it is closed rather than sent.
  ABANDON_AFTER = 1.day

  belongs_to :notification, inverse_of: :deliveries

  enum :status, { pending: "pending", sent: "sent", failed: "failed", skipped: "skipped" }, validate: true

  validates :channel, inclusion: { in: CHANNELS }
  validates :channel, uniqueness: { scope: :notification_id }

  scope :overdue, -> { pending.where(created_at: ..OVERDUE_AFTER.ago) }

  # Picks up deliveries that were left pending. Recent ones are queued again; ones too old to be
  # worth sending are closed as failed so the screens do not show them as waiting for ever.
  # Returns how many were queued again.
  def self.requeue_overdue
    overdue.where(created_at: ...ABANDON_AFTER.ago).find_each do |delivery|
      delivery.update!(status: "failed", detail: "The app was interrupted before this could be sent.")
    end

    queued = 0
    overdue.find_each do |delivery|
      DeliverNotificationJob.perform_later(delivery)
      queued += 1
    end
    queued
  end

  def overdue?
    pending? && created_at <= OVERDUE_AFTER.ago
  end

  def channel_label
    Notifications::Settings::CHANNEL_LABELS.fetch(channel, channel.to_s.humanize)
  end

  # Makes the attempt. A temporary problem is recorded and raised so the job retries it later;
  # everything else ends the delivery one way or the other. Does nothing if it already ended or
  # if another worker is making the attempt right now.
  def deliver!
    return unless pending?
    return skip!("#{notification.recipient.name} is no longer active.") unless notification.recipient.active?
    return skip!("Hourly limit of #{limit} reached. The alert is still in the app.") if over_limit?
    return unless claim_attempt

    outcome = channel_class.new(self).call
    update!(
      status: "sent", sent_at: Time.current, detail: nil,
      destination: outcome.destination, provider_reference: outcome.reference
    )
  rescue Notifications::Skipped => error
    skip!(error.message)
  rescue Notifications::PermanentError => error
    update!(status: "failed", detail: error.message.truncate(300))
  rescue Notifications::TemporaryError => error
    update!(detail: error.message.truncate(300), claimed_at: nil)
    raise
  rescue *DATABASE_TROUBLE
    raise
  rescue StandardError => error
    # Whatever this is, it is not going to fix itself, and a delivery left pending would look
    # like it was still on its way. Close it and let the error tracker know.
    Rails.error.report(error, handled: true, context: { notification_delivery_id: id })
    update!(status: "failed", detail: "Something went wrong (#{error.class.name}).")
  end

  # Called when the retries have run out.
  def give_up!(error)
    update!(status: "failed", detail: "Gave up after #{attempts} attempts. #{error.message}".truncate(300))
  end

  private

  # Counts the attempt and puts a hold on the delivery before it is made. The update matches one
  # row for the first worker and nothing for any other, even one that read the row a moment ago,
  # so the same alert is never sent by two workers at once. A hold left by a worker that died
  # runs out after CLAIM_TIMEOUT.
  def claim_attempt
    now = Time.current
    taken = self.class.where(id: id, status: "pending")
      .where("claimed_at IS NULL OR claimed_at <= ?", now - CLAIM_TIMEOUT)
      .update_all([ "claimed_at = ?, attempts = attempts + 1, updated_at = ?", now, now ]) == 1
    reload if taken
    taken
  end

  def channel_class
    "Notifications::Channels::#{channel.camelize}".constantize
  end

  def limit
    Notifications::Settings.hourly_limit(channel)
  end

  # Only a delivery that is still pending can be skipped, so a worker working from an old copy
  # cannot overwrite one that another worker has just sent.
  def skip!(reason)
    self.class.where(id: id, status: "pending").update_all(status: "skipped", detail: reason, updated_at: Time.current)
    reload
  end

  # Counts this person's earlier deliveries on this channel in the last hour, so the cap holds
  # even when many alerts arrive at once: the 21st is the one that is held back, not a random one.
  def over_limit?
    earlier = self.class.joins(:notification).where(
      notifications: { recipient_id: notification.recipient_id },
      notification_deliveries: {
        channel: channel, status: %w[pending sent], created_at: 1.hour.ago.., id: ...id
      }
    )
    earlier.count >= limit
  end
end
