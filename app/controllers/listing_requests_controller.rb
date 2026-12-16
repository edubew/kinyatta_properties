class ListingRequestsController < ApplicationController
  allow_unauthenticated_access

  rate_limit to: 5, within: 10.minutes, only: :create

  def new
    @listing_request = ListingRequest.new
  end

  def create
    @listing_request = ListingRequest.new(listing_request_params)

    if @listing_request.save
      redirect_to new_listing_request_path,
        notice: "Thank you. Your property details have been sent to our team. We will contact you using the details provided."
    else
      render :new, status: :unprocessable_content
    end
  end

  private

  def listing_request_params
    params.expect(
      listing_request: [
        :name,
        :phone,
        :email,
        :kind,
        :purpose,
        :location,
        :price,
        :details
      ]
    )
  end
end
