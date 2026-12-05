class PropertiesController < ApplicationController
  def index
    @properties = Property.published.with_attached_photos.order(updated_at: :desc)
  end

  def show
    @property = Property.published.find(params.expect(:id))
    @enquiry = Enquiry.new(property: @property)
  end
end
