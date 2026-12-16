class ListingRequestsControllerTest < ActionDispatch::IntegrationTest
  test "visitors can view the listing request form" do
    get new_listing_request_path

    assert_response :success
    assert_select "form.listing-request-form"
    assert_select "input[name='listing_request[name]']"
    assert_select "input[name='listing_request[phone]']"
  end

  test "visitor submissions are saved as pending without admin-controlled fields" do
    assert_difference("ListingRequest.count", 1) do
      post listing_requests_path, params: {
        listing_request: valid_attributes.merge(
          status: "accepted",
          assigned_agent_id: users(:agent).id,
          property_id: properties(:sample_house).id,
          admin_notes: "This should not be accepted"
        )
      }
    end

    listing_request = ListingRequest.order(:id).last

    assert_redirected_to new_listing_request_path
    assert_equal "pending", listing_request.status
    assert_nil listing_request.assigned_agent
    assert_nil listing_request.property
    assert_nil listing_request.admin_notes
  end

  test "invalid submissions are not saved" do
    assert_no_difference("ListingRequest.count") do
      post listing_requests_path, params: {
        listing_request: valid_attributes.merge(name: "")
      }
    end

    assert_response :unprocessable_content
    assert_select ".listing-request-errors"
  end

  private

  def valid_attributes
    {
      name: "Amina Owner",
      phone: "0712 345 678",
      email: "AMINA@EXAMPLE.COM",
      kind: "house",
      purpose: "sale",
      location: "Karen, Nairobi",
      price: "45000000",
      details: "A three-bedroom house with a garden."
    }
  end
end
