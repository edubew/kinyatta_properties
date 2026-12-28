module Notifications
  # Tells the team about a new enquiry: an in-app alert for everyone who should know, and a
  # delivery for each outside channel they are set up for. Safe to run twice for the same
  # enquiry (a retried job): no one gets a second alert, and a delivery is queued only by the run
  # that created it. One that was created but never queued (the app stopped in between) is
  # picked up by NotificationDelivery.requeue_overdue.
  class EnquiryAlert
    KIND = "new_enquiry".freeze

    def initialize(enquiry)
      @enquiry = enquiry
    end

    def call
      recipients.each do |user|
        notification = Notification.find_or_create_by!(recipient: user, kind: KIND, subject: @enquiry)

        Settings.channels_for(user).each do |channel|
          delivery = notification.deliveries.find_or_create_by!(channel: channel)
          DeliverNotificationJob.perform_later(delivery) if delivery.previously_new_record?
        end
      end
    end

    private

    # The owner always, and the agent whose listing it is. A general enquiry has no agent.
    # Someone who has been deactivated is not alerted.
    def recipients
      people = User.owner.active.to_a
      agent = @enquiry.property&.agent
      people << agent if agent&.active?
      people.uniq
    end
  end
end
