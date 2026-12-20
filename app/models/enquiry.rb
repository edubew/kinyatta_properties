class Enquiry < ApplicationRecord
  STATUS_LABELS = { "pending" => "New", "contacted" => "Contacted", "closed" => "Closed" }.freeze

  belongs_to :property, optional: true
  belongs_to :contact, optional: true, inverse_of: :enquiries
  has_many :follow_ups, dependent: :nullify

  scope :visible_to, ->(user) { user.owner? ? all : where(property: Property.visible_to(user)) }

  enum :status, { pending: "pending", contacted: "contacted", closed: "closed" }, validate: true

  normalizes :phone, with: ->(phone) { phone.gsub(/[^\d+]/, "") }
  normalizes :email, with: ->(email) { email.strip.downcase }

  validates :name, presence: true, length: { maximum: 100 }
  validates :phone, format: { with: /\A\+?\d{9,15}\z/, message: "should be a valid phone number" }
  validates :email, format: { with: URI::MailTo::EMAIL_REGEXP }, allow_blank: true
  validates :message, length: { maximum: 2000 }

  def status_label
    STATUS_LABELS.fetch(status, status.to_s.humanize)
  end
end
