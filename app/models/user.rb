class User < ApplicationRecord
  has_secure_password
  has_many :sessions, dependent: :destroy
  has_many :properties, foreign_key: :agent_id, inverse_of: :agent, dependent: :restrict_with_error
  has_many :contacts,
  foreign_key: :agent_id,
  inverse_of: :agent,
  dependent: :restrict_with_error
  has_many :assigned_listing_requests,
  class_name: "ListingRequest",
  foreign_key: :assigned_agent_id,
  inverse_of: :assigned_agent,
  dependent: :restrict_with_error

  enum :role, { agent: "agent", owner: "owner" }, validate: true

  normalizes :email_address, with: ->(email) { email.strip.downcase }
  normalizes :phone, with: ->(phone) { phone.gsub(/[^\d+]/, "") }

  validates :name, presence: true, length: { maximum: 100 }
  validates :email_address, presence: true, uniqueness: true, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :phone, format: { with: /\A\+?\d{9,15}\z/, message: "should be a valid phone number" }
  validates :password, length: { minimum: 10 }, allow_nil: true

  scope :active, -> { where(deactivated_at: nil) }

  validate :owner_stays_active

  def active?
    deactivated_at.nil?
  end

  def deactivate!
    transaction do
      update!(deactivated_at: Time.current)
      sessions.destroy_all
    end
  end

  def reactivate!
    update!(deactivated_at: nil)
  end

  private

  def owner_stays_active
    errors.add(:base, "The owner account cannot be deactivated") if owner? && deactivated_at.present?
  end
end
