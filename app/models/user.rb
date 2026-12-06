class User < ApplicationRecord
  has_secure_password
  has_many :sessions, dependent: :destroy
  has_many :properties, foreign_key: :agent_id, inverse_of: :agent, dependent: :restrict_with_error

  enum :role, { agent: "agent", owner: "owner" }, validate: true

  normalizes :email_address, with: ->(email) { email.strip.downcase }
  normalizes :phone, with: ->(phone) { phone.gsub(/[^\d+]/, "") }

  validates :name, presence: true, length: { maximum: 100 }
  validates :email_address, presence: true, uniqueness: true, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :phone, format: { with: /\A\+?\d{9,15}\z/, message: "should be a valid phone number" }
  validates :password, length: { minimum: 10 }, allow_nil: true
end
