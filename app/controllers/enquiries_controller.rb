class EnquiriesController < ApplicationController
  allow_unauthenticated_access
  
  rate_limit to: 5, within: 10.minutes, only: :create

  def create
    @property = Property.published.find(params.expect(:property_id))
    @enquiry = @property.enquiries.new(enquiry_params)

    if @enquiry.save
      redirect_to property_path(@property), notice: "Thanks, your enquiry has been sent."
    else
      render "properties/show", status: :unprocessable_content
    end
  end

  private

  def enquiry_params
    params.expect(enquiry: [ :name, :phone, :email, :message ])
  end
end
