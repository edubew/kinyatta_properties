class ListingRequest < ApplicationRecord
  KINDS = {
    "house" => "House",
    "apartment" => "Apartment",
    "land" => "Land"
  }.freeze

  PURPOSES = {
    "sale" => "For sale",
    "rent" => "For rent"
  }.freeze

  STATUS_LABELS = {
    "pending" => "New",
    "contacted" => "Contacted",
    "accepted" => "Accepted",
    "declined" => "Declined",
    "listed" => "Listed"
  }.freeze

  belongs_to :assigned_agent,
    class_name: "User",
    optional: true,
    inverse_of: :assigned_listing_requests

  belongs_to :property,
    optional: true,
    inverse_of: :listing_request

  enum :kind, {
    house: "house",
    apartment: "apartment",
    land: "land"
  }, validate: true

  enum :purpose, {
    sale: "sale",
    rent: "rent"
  }, validate: true

  enum :status, {
    pending: "pending",
    contacted: "contacted",
    accepted: "accepted",
    declined: "declined",
    listed: "listed"
  }, validate: true

  normalizes :phone, with: ->(phone) {
    phone.gsub(/[^\d+]/, "")
  }

  normalizes :email, with: ->(email) {
    email.strip.downcase
  }

  scope :visible_to, ->(user) {
    user.owner? ? all : where(assigned_agent: user)
  }

  validates :name, presence: true, length: { maximum: 100 }
  validates :phone,
    presence: true,
    format: {
      with: /\A\+?\d{9,15}\z/,
      message: "should be a valid phone number"
    }

  validates :email,
    format: { with: URI::MailTo::EMAIL_REGEXP },
    allow_blank: true

  validates :kind, :purpose, :location, presence: true
  validates :location, length: { maximum: 150 }

  validates :price,
    numericality: {
      only_integer: true,
      greater_than_or_equal_to: 0
    },
    allow_nil: true

  validates :details, length: { maximum: 3000 }
  validates :admin_notes, length: { maximum: 3000 }

  validate :assigned_agent_must_be_active_agent
  validate :listed_request_must_have_property
  validate :property_must_belong_to_assigned_agent

  def reference
    format("LR-%05d", id) if id
  end

  def status_label
    STATUS_LABELS.fetch(status, status.to_s.humanize)
  end

  private

  def assigned_agent_must_be_active_agent
    return if assigned_agent.nil?
    return if assigned_agent.agent? && assigned_agent.active?

    errors.add(:assigned_agent, "must be an active agent")
  end

  def listed_request_must_have_property
    return unless listed?
    return if property.present?

    errors.add(:property, "must be linked before a request can be marked as listed")
  end

  def property_must_belong_to_assigned_agent
    return unless property.present? && assigned_agent.present?
    return if property.agent_id == assigned_agent_id

    errors.add(:property, "must belong to the assigned agent")
  end
end
