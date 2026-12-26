class EnquiriesController < ApplicationController
  allow_unauthenticated_access

  rate_limit to: 5, within: 10.minutes, only: %i[create general]

  def create
    @property = Property.published.find(params.expect(:property_id))
    @enquiry = @property.enquiries.new(enquiry_params)

    if @enquiry.save
      redirect_to property_path(@property), notice: "Thanks, your enquiry has been sent."
    else
      render "properties/show", status: :unprocessable_content
    end
  end

  def general
    @enquiry = Enquiry.new(general_enquiry_params)

    if @enquiry.save
      redirect_to contact_path, notice: "Thanks, your question has been sent."
    else
      render "public_pages/contact", status: :unprocessable_content
    end
  end

  private

  def enquiry_params
    params.expect(enquiry: [ :name, :phone, :email, :message ])
  end

  def general_enquiry_params
    params.expect(enquiry: [
      :name, :phone, :email, :message,
      :interest, :property_kind, :areas, :budget, :min_bedrooms, :timeline
    ])
  end
end
