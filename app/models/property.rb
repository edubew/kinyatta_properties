class Property < ApplicationRecord
  HOME_FIELDS = %i[bedrooms bathrooms parking_spaces floor_area_sqm].freeze
  LAND_FIELDS = %i[land_size land_size_unit title_type road_access has_water has_electricity].freeze

  LAND_SIZE_UNITS = {
    "acres" => "acres",
    "hectares" => "hectares",
    "plots_50*100" => "plots (50 * 100 ft)"
  }.freeze

  TITLE_TYPES = {
    "freehold" => "Freehold",
    "leasehold" => "Leasehold"
  }.freeze

  PHOTO_TYPES = %w[image/jpeg image/png image/webp].freeze

  # What the public listing page says we have checked. Each column holds the date the check
  # was completed; no date means it has not been done. Change the wording here and the
  # listing page follows. Do not add a check unless someone really does it.
  VERIFICATION_CHECKS = {
    confirmed_available_on: "Availability confirmed",
    title_searched_on: "Title search at the land registry",
    site_visited_on: "Site visited by our team",
    seller_verified_on: "Seller identity and authority verified"
  }.freeze

  # The checks staff fill in by hand. They cannot be dated in the future.
  DATED_CHECKS = %i[title_searched_on site_visited_on seller_verified_on].freeze

  VerificationCheck = Data.define(:label, :date) do
    def done? = !date.nil?
  end

  enum :kind, { house: "house", apartment: "apartment", land: "land" }, validate: true
  enum :status, { draft: "draft", published: "published", archived: "archived" }, validate: true
  enum :purpose, { sale: "sale", rent: "rent" }, validate: true

  has_many_attached :photos
  has_many :enquiries, dependent: :restrict_with_error
  belongs_to :agent, class_name: "User", inverse_of: :properties
  has_one :listing_request, inverse_of: :property, dependent: :restrict_with_error
  scope :visible_to, ->(user) { user.owner? ? all : where(agent: user) }

  def cover_photo
    attachments = photos_attachments.sort_by(&:id)
    attachments.find { |attachment| attachment.id == cover_photo_id } || attachments.first
  end

  def photos_cover_first
    cover = cover_photo
    cover ? [ cover ] + (photos_attachments.sort_by(&:id) - [ cover ]) : []
  end

  before_validation :clear_fields_for_other_kind

  validates :title, :location, presence: true
  validates :price, numericality: { only_integer: true, greater_than_or_equal_to: 0 }, allow_nil: true
  validates :bedrooms, :bathrooms, :parking_spaces, :floor_area_sqm, numericality: { only_integer: true, greater_than_or_equal_to: 0 }, allow_nil: true
  validates :land_size, numericality: { greater_than: 0 }, allow_nil: true
  validates :land_size, :land_size_unit, presence: true, if: :land?
  validates :land_size_unit, inclusion: { in: LAND_SIZE_UNITS.keys }, allow_blank: true
  validates :title_type, inclusion: { in: TITLE_TYPES.keys }, allow_blank: true
  validate  :photos_must_be_images
  validate  :check_dates_are_not_in_the_future

  def home?
    house? || apartment?
  end

  def verification_checks
    VERIFICATION_CHECKS.map { |attribute, label| VerificationCheck.new(label: label, date: self[attribute]) }
  end

  # short code for Whatsapp messages and phone calls
  def reference
    format("REF-%04d", id) if id
  end

  private

  def clear_fields_for_other_kind
    fields = land? ? HOME_FIELDS : LAND_FIELDS
    fields.each { |field| self[field] = nil }
  end

  def check_dates_are_not_in_the_future
    DATED_CHECKS.each do |attribute|
      errors.add(attribute, "cannot be in the future") if self[attribute]&.after?(Date.current)
    end
  end

  def photos_must_be_images
    return if photos.all? { |photo| photo.content_type.in?(PHOTO_TYPES) }

    errors.add(:photos, "must be JPEG, PNG or WebP images")
  end
end
