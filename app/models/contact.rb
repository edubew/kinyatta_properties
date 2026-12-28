class Contact < ApplicationRecord
  CONTACT_TYPES = {
    "buyer" => "Buyer",
    "seller" => "Seller",
    "both" => "Buyer & seller"
  }.freeze

  # Where a contact is in the sales conversation. The keys are what gets stored; the labels are
  # the business's words and can be changed freely. "client" is the end of the line: a contact
  # that has become a client stays one, and keeps the whole history that led there.
  STAGES = {
    "new_lead" => "New lead",
    "contacted" => "Contacted",
    "viewing" => "Viewing arranged",
    "negotiating" => "Negotiating",
    "client" => "Client",
    "lost" => "Lost"
  }.freeze

  OPEN_STAGES = %w[new_lead contacted viewing negotiating].freeze

  SOURCES = {
    "website" => "Website enquiry",
    "phone_call" => "Phone call",
    "whatsapp" => "WhatsApp",
    "referral" => "Referral",
    "marketing" => "Marketing",
    "walk_in" => "Walk-in",
    "other" => "Other"
  }.freeze

  LOST_REASONS = {
    "price" => "Price too high",
    "bought_elsewhere" => "Bought or rented elsewhere",
    "no_response" => "No response",
    "not_ready" => "Not ready yet",
    "other" => "Other"
  }.freeze

  # An open lead with no activity and nothing scheduled for this long is flagged as needing attention.
  STALE_AFTER = 7.days

  # The latest thing that happened to a contact: created, moved stage, or logged activity.
  LAST_ACTIVITY_SQL = <<~SQL.squish.freeze
    GREATEST(contacts.created_at, contacts.stage_changed_at,
      (SELECT MAX(interactions.occurred_at) FROM interactions WHERE interactions.contact_id = contacts.id))
  SQL

  belongs_to :agent, class_name: "User", inverse_of: :contacts

  has_many :enquiries, inverse_of: :contact, dependent: :nullify
  has_many :follow_ups, dependent: :restrict_with_error
  has_many :interactions, dependent: :restrict_with_error

  enum :contact_type, {
    buyer: "buyer",
    seller: "seller",
    both: "both"
  }, validate: true

  enum :stage, {
    new_lead: "new_lead",
    contacted: "contacted",
    viewing: "viewing",
    negotiating: "negotiating",
    client: "client",
    lost: "lost"
  }, prefix: true, validate: true

  enum :source, {
    website: "website",
    phone_call: "phone_call",
    whatsapp: "whatsapp",
    referral: "referral",
    marketing: "marketing",
    walk_in: "walk_in",
    other: "other"
  }, prefix: true, validate: true

  scope :visible_to, ->(user) {
    user.owner? ? all : where(agent: user)
  }

  scope :open_pipeline, -> { where(stage: OPEN_STAGES) }

  # Do not call .count on this: it adds a computed column. Count before applying it.
  scope :with_last_activity, -> { select("contacts.*", "#{LAST_ACTIVITY_SQL} AS last_activity_at") }

  scope :stale, -> {
    open_pipeline
      .where("#{LAST_ACTIVITY_SQL} < ?", STALE_AFTER.ago)
      .where("NOT EXISTS (SELECT 1 FROM follow_ups WHERE follow_ups.contact_id = contacts.id AND follow_ups.status = 'pending')")
  }

  normalizes :phone, with: ->(phone) {
    normalized = phone.gsub(/[^\d+]/, "")

    case normalized
    when /\A0\d{9}\z/
      "+254#{normalized[1..]}"
    when /\A254\d{9}\z/
      "+#{normalized}"
    else
      normalized
    end
  }

  normalizes :email, with: ->(email) {
    email.strip.downcase
  }

  validates :name, presence: true, length: { maximum: 100 }

  validates :phone,
    presence: true,
    format: {
      with: /\A\+?\d{9,15}\z/,
      message: "should be a valid phone number"
    },
    uniqueness: { scope: :agent_id }

  validates :email,
    format: { with: URI::MailTo::EMAIL_REGEXP },
    allow_blank: true

  validates :lost_reason, inclusion: { in: LOST_REASONS.keys }, if: :stage_lost?
  validates :lost_reason, absence: true, unless: :stage_lost?
  validate :client_stage_is_final, on: :update
  validate :agent_is_active, if: :agent_id_changed?

  def stage_label
    STAGES.fetch(stage, stage.to_s.humanize)
  end

  def source_label
    SOURCES.fetch(source, source.to_s.humanize)
  end

  def lost_reason_label
    LOST_REASONS[lost_reason]
  end

  def open?
    OPEN_STAGES.include?(stage)
  end

  # Present when the contact was loaded through .with_last_activity; computed otherwise.
  def last_activity_at
    return self[:last_activity_at] if has_attribute?(:last_activity_at)

    [ created_at, stage_changed_at, interactions.maximum(:occurred_at) ].compact.max
  end

  # Moves the contact to another stage and writes the move into its history, together or not
  # at all. Becoming a client is recorded once, with its date. A lost contact needs a reason.
  def move_to_stage!(new_stage, by:, lost_reason: nil, note: nil)
    new_stage = new_stage.to_s
    raise ArgumentError, "Unknown stage: #{new_stage.inspect}" unless STAGES.key?(new_stage)
    return self if new_stage == stage

    previous_stage = stage
    now = Time.current

    reason = lost_reason.presence if new_stage == "lost"
    converted = new_stage == "client" ? (converted_at || now) : converted_at

    transaction do
      update!(stage: new_stage, stage_changed_at: now, lost_reason: reason, converted_at: converted)
      interactions.create!(
        user: by, kind: "stage_change", from_stage: previous_stage, to_stage: new_stage,
        body: note.presence, occurred_at: now
      )
    end

    self
  end

  # Hands the contact to another team member and records who did it.
  def reassign_to!(new_agent, by:)
    return self if new_agent == agent

    previous_agent = agent

    transaction do
      update!(agent: new_agent)
      interactions.create!(
        user: by, kind: "assignment", occurred_at: Time.current,
        body: "Reassigned from #{previous_agent.name} to #{new_agent.name}."
      )
    end

    self
  end

  # Adds an enquiry to the history, once. Safe to call again for the same enquiry.
  def log_enquiry!(enquiry)
    interactions.find_or_create_by!(kind: "enquiry", enquiry: enquiry) do |interaction|
      interaction.body = enquiry_summary(enquiry).truncate(Interaction::BODY_LIMIT)
      interaction.occurred_at = enquiry.created_at
    end
  end

  private

  def enquiry_summary(enquiry)
    brief = enquiry.brief_details.map { |label, value| "#{label}: #{value}" }.join(", ")

    [
      enquiry.property ? "About #{enquiry.property.title}." : "General enquiry.",
      enquiry.message.presence,
      brief.presence
    ].compact.join("\n")
  end

  def client_stage_is_final
    return unless stage_was == "client" && stage != "client"

    errors.add(:stage, "cannot change once a contact has become a client")
  end

  def agent_is_active
    errors.add(:agent, "must be an active team member") unless agent&.active?
  end
end
