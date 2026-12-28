class Admin::NotificationsController < Admin::BaseController
  PAGE_SIZE = 50

  def index
    visible = Notification.visible_to(Current.user)

    @unread_count = visible.unread.count
    @notifications = visible.newest_first.limit(PAGE_SIZE).preload(:deliveries, :subject).to_a

    enquiries = @notifications.filter_map { |notification| notification.subject if notification.subject.is_a?(Enquiry) }
    ActiveRecord::Associations::Preloader.new(records: enquiries, associations: :property).call

    @channels = Notifications::Settings::CHANNEL_LABELS if Current.user.owner?
  end

  def mark_all_read
    Notification.mark_all_read_for(Current.user)

    redirect_to admin_notifications_path, notice: "Everything is marked as read."
  end
end
