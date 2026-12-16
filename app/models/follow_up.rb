class FollowUp < ApplicationRecord
  belongs_to :contact
  belongs_to :enquiry, optional: true

  enum :status, {
    pending: "pending",
    completed: "completed"
  }, validate: true

  scope :visible_to, ->(user) {
    joins(:contact).merge(Contact.visible_to(user))
  }

  scope :overdue, -> {
    pending.where("due_on < ?", Date.current)
  }

  scope :upcoming, -> {
    pending.where("due_on >= ?", Date.current)
  }

  validates :title, presence: true, length: { maximum: 150 }
  validates :due_on, presence: true

  validate :enquiry_belongs_to_contact

  before_validation :synchronize_completed_at

  private

  def synchronize_completed_at
    if completed?
      self.completed_at ||= Time.current
    else
      self.completed_at = nil
    end
  end

  def enquiry_belongs_to_contact
    return unless enquiry && contact

    return if enquiry.contact_id == contact.id

    errors.add(:enquiry, "must be associated with this contact")
  end
end
