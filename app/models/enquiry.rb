class Enquiry < ApplicationRecord
  STATUS_LABELS = { "pending" => "New", "contacted" => "Contacted", "closed" => "Closed" }.freeze

  # The optional brief on the contact form. Keys are what gets stored, labels are what people read.
  INTERESTS = {
    "buy" => "Buying a property",
    "rent" => "Renting a property",
    "sell" => "Selling a property",
    "valuation" => "Property valuation",
    "other" => "General enquiry"
  }.freeze

  # Budget and bedrooms only mean something to someone buying or renting.
  SEEKING = %w[buy rent].freeze

  # People selling or asking for a valuation are sellers when saved as a contact.
  SELLING = %w[sell valuation].freeze

  PROPERTY_KINDS = { "house" => "House", "apartment" => "Apartment", "land" => "Land" }.freeze

  # Same "up to" steps as the search form on the properties page.
  BUDGETS = {
    "up_to_10m" => "Up to KES 10M",
    "up_to_25m" => "Up to KES 25M",
    "up_to_50m" => "Up to KES 50M",
    "up_to_100m" => "Up to KES 100M",
    "over_100m" => "Over KES 100M"
  }.freeze

  TIMELINES = {
    "now" => "As soon as possible",
    "three_months" => "Within 3 months",
    "six_months" => "Within 6 months",
    "exploring" => "Just exploring"
  }.freeze

  # Filters on the properties page that the contact form understands.
  SEARCH_FILTERS = %w[purpose kind location max_price beds].freeze

  belongs_to :property, optional: true
  belongs_to :contact, optional: true, inverse_of: :enquiries
  has_many :follow_ups, dependent: :nullify
  has_many :notifications, as: :subject, dependent: :destroy

  scope :visible_to, ->(user) { user.owner? ? all : where(property: Property.visible_to(user)) }

  enum :status, { pending: "pending", contacted: "contacted", closed: "closed" }, validate: true

  normalizes :phone, with: ->(phone) { phone.gsub(/[^\d+]/, "") }
  normalizes :email, with: ->(email) { email.strip.downcase }
  normalizes :interest, :property_kind, :budget, :timeline, with: ->(value) { value.presence }
  normalizes :areas, with: ->(areas) { areas.squish.presence }

  before_validation :drop_buyer_fields_for_other_interests
  after_create_commit :alert_the_team

  validates :name, presence: true, length: { maximum: 100 }
  validates :phone, format: { with: /\A\+?\d{9,15}\z/, message: "should be a valid phone number" }
  validates :email, format: { with: URI::MailTo::EMAIL_REGEXP }, allow_blank: true
  validates :message, length: { maximum: 2000 }
  validates :interest, inclusion: { in: INTERESTS.keys }, allow_blank: true
  validates :property_kind, inclusion: { in: PROPERTY_KINDS.keys }, allow_blank: true
  validates :budget, inclusion: { in: BUDGETS.keys }, allow_blank: true
  validates :timeline, inclusion: { in: TIMELINES.keys }, allow_blank: true
  validates :areas, length: { maximum: 200 }
  validates :min_bedrooms, numericality: { only_integer: true, greater_than_or_equal_to: 1, less_than_or_equal_to: 10 },
    allow_nil: true

  # Turns the filters of a search that found nothing into the starting point of a brief,
  # so the visitor does not have to type them again. Anything unrecognised is left out.
  def self.brief_from_search(filters)
    search = filters.to_h.slice(*SEARCH_FILTERS).select { |_key, value| value.is_a?(String) && value.present? }
    return {} if search.empty?

    beds = search["beds"].to_i
    {
      interest: search["purpose"] == "rent" ? "rent" : "buy",
      property_kind: search["kind"].presence_in(PROPERTY_KINDS.keys),
      areas: search["location"]&.squish&.first(200),
      budget: "up_to_#{search["max_price"].to_i / 1_000_000}m".presence_in(BUDGETS.keys),
      min_bedrooms: (beds if beds.between?(1, 10))
    }.compact
  end

  def status_label
    STATUS_LABELS.fetch(status, status.to_s.humanize)
  end

  def suggested_contact_type
    SELLING.include?(interest) ? "seller" : "buyer"
  end

  # What the person told us they want, as label and value pairs. Empty when they skipped the brief.
  def brief_details
    [
      [ "Looking to", INTERESTS[interest] ],
      [ "Property type", PROPERTY_KINDS[property_kind] ],
      [ "Areas", areas ],
      [ "Budget", BUDGETS[budget] ],
      [ "Bedrooms", min_bedrooms && "#{min_bedrooms}+" ],
      [ "Timeline", TIMELINES[timeline] ]
    ].reject { |_label, value| value.blank? }
  end

  private

  # Runs in the background, so the visitor never waits on it. If even queueing it fails, the
  # enquiry is still saved and the problem is reported rather than shown to the visitor.
  def alert_the_team
    NotifyOfEnquiryJob.perform_later(self)
  rescue StandardError => error
    Rails.error.report(error, handled: true, context: { enquiry_id: id })
  end

  def drop_buyer_fields_for_other_interests
    return if interest.blank? || SEEKING.include?(interest)

    self.budget = nil
    self.min_bedrooms = nil
  end
end
