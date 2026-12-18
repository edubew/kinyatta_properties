class PropertiesController < ApplicationController
  allow_unauthenticated_access

  def index
    @properties = Property.published.with_attached_photos.order(updated_at: :desc)
    @properties = @properties.where("location ILIKE ?", "%#{sanitize_search(params[:location])}%") if params[:location].present?
    @properties = @properties.where(kind: params[:kind]) if params[:kind].present? && Property.kinds.key?(params[:kind])
    @properties = @properties.where(purpose: params[:purpose]) if params[:purpose].present? && Property.purposes.key?(params[:purpose])
    @properties = @properties.where("bedrooms >= ?", params[:beds].to_i) if params[:beds].present? && params[:beds].to_i.positive?
    @properties = @properties.where("price >= ?", params[:min_price].to_i) if params[:min_price].present? && params[:min_price].to_i.positive?
    @properties = @properties.where("price <= ?", params[:max_price].to_i) if params[:max_price].present? && params[:max_price].to_i.positive?

    @featured_properties = @properties.to_a
      .sort_by { |property| property.land? ? 1 : 0 }
      .first(6)
  end

  def show
    @property = Property.published.find(params.expect(:id))
    @enquiry = Enquiry.new(property: @property)
    @similar_properties = Property.published
      .with_attached_photos
      .where(kind: @property.kind)
      .where.not(id: @property.id)
      .order(updated_at: :desc)
      .limit(3)
  end

  private

  def sanitize_search(value)
    ActiveRecord::Base.sanitize_sql_like(value.to_s.strip)
  end
end
