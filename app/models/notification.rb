# An alert for one person about one thing. It is what shows in the notification feed (with
# its read state) and the parent of the email and SMS deliveries sent about it.
class Notification < ApplicationRecord
  KINDS = %w[new_enquiry].freeze

  belongs_to :recipient, class_name: "User"
  belongs_to :subject, polymorphic: true
  has_many :deliveries, class_name: "NotificationDelivery", dependent: :destroy, inverse_of: :notification

  validates :kind, inclusion: { in: KINDS }
  validates :recipient_id, uniqueness: { scope: %i[kind subject_type subject_id] }

  scope :unread, -> { where(read_at: nil) }
  scope :newest_first, -> { order(created_at: :desc, id: :desc) }

  # What a person may see in their feed: their own alerts, and for an enquiry only while they
  # can still see that enquiry (an agent whose listing was reassigned loses sight of its leads).
  scope :visible_to, ->(user) {
    where(recipient: user).where(
      "notifications.subject_type <> 'Enquiry' OR notifications.subject_id IN (?)",
      Enquiry.visible_to(user).select(:id)
    )
  }

  def self.mark_read_for(user, subject)
    where(recipient: user, subject: subject).unread.update_all(read_at: Time.current)
  end

  def self.mark_all_read_for(user)
    visible_to(user).unread.update_all(read_at: Time.current)
  end

  def read?
    read_at.present?
  end

  def text
    Notifications::EnquiryText.new(subject)
  end
end
