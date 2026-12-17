class PropertiesController < ApplicationController
  allow_unauthenticated_access

  def index
    @properties = Property.published.with_attached_photos.order(updated_at: :desc)
    @properties = @properties.where("location ILIKE ?", "%#{sanitize_search(params[:location])}%") if params[:location].present?
    @properties = @properties.where(kind: params[:kind]) if params[:kind].present? && Property.kinds.key?(params[:kind])
    @properties = @properties.where("bedrooms >= ?", params[:beds].to_i) if params[:beds].present? && params[:beds].to_i.positive?
  end

  def show
    @property = Property.published.find(params.expect(:id))
    @enquiry = Enquiry.new(property: @property)
  end

  private

  def sanitize_search(value)
    ActiveRecord::Base.sanitize_sql_like(value.to_s.strip)
  end
end
