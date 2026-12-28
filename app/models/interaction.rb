# One entry in a contact's history. People log calls, messages, viewings and notes; the system
# adds the rest (enquiry received, stage changed, reassigned). Entries are never edited or
# deleted, so the history can be trusted. A mistake is corrected with a new note.
class Interaction < ApplicationRecord
  KINDS = {
    "call" => "Call",
    "whatsapp" => "WhatsApp",
    "email" => "Email",
    "sms" => "SMS",
    "meeting" => "Meeting",
    "viewing" => "Viewing",
    "note" => "Note",
    "enquiry" => "Enquiry received",
    "stage_change" => "Stage changed",
    "assignment" => "Reassigned"
  }.freeze

  # What a person can log by hand. The rest are written by the system.
  # The most a single entry can hold. An enquiry's own message can be this long before the summary
  # around it is added, so the summary is cut to fit rather than refused.
  BODY_LIMIT = 2000

  LOGGABLE_KINDS = %w[call whatsapp email sms meeting viewing note].freeze

  belongs_to :contact
  belongs_to :user, optional: true
  belongs_to :enquiry, optional: true

  before_validation { self.occurred_at ||= Time.current }

  validates :kind, inclusion: { in: KINDS.keys }
  validates :body, presence: true, if: -> { LOGGABLE_KINDS.include?(kind) }
  validates :body, length: { maximum: BODY_LIMIT }
  validates :to_stage, presence: true, if: -> { kind == "stage_change" }
  validates :from_stage, :to_stage, inclusion: { in: Contact::STAGES.keys }, allow_nil: true
  validate :occurred_at_is_not_in_the_future

  scope :newest_first, -> { order(occurred_at: :desc, id: :desc) }

  def kind_label
    KINDS.fetch(kind, kind.to_s.humanize)
  end

  # Saved entries are read-only: update and destroy raise ActiveRecord::ReadOnlyRecord.
  def readonly?
    persisted? || super
  end

  private

  def occurred_at_is_not_in_the_future
    errors.add(:occurred_at, "cannot be in the future") if occurred_at&.after?(5.minutes.from_now)
  end
end
