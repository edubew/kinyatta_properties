class Contact < ApplicationRecord
  CONTACT_TYPES = {
    "buyer" => "Buyer",
    "seller" => "Seller",
    "both" => "Buyer & seller"
  }.freeze

  belongs_to :agent, class_name: "User", inverse_of: :contacts

  has_many :enquiries, inverse_of: :contact, dependent: :nullify
  has_many :follow_ups, dependent: :restrict_with_error

  enum :contact_type, {
    buyer: "buyer",
    seller: "seller",
    both: "both"
  }, validate: true

  scope :visible_to, ->(user) {
    user.owner? ? all : where(agent: user)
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
end
