class Admin::ListingRequestsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @owner = users(:owner)
    @agent = users(:agent)

    @unassigned_request = create_listing_request
    @assigned_request = create_listing_request(assigned_agent: @agent)
  end

  test "owner can see assigned and unassigned requests" do
    sign_in_as @owner

    get admin_listing_requests_path

    assert_response :success
    assert_select "a", text: @unassigned_request.reference
    assert_select "a", text: @assigned_request.reference
  end

  test "agent sees only requests assigned to them" do
    sign_in_as @agent

    get admin_listing_requests_path

    assert_response :success
    assert_select "a", text: @assigned_request.reference
    assert_select "a", text: @unassigned_request.reference, count: 0
  end

  test "agent receives not found when accessing an unassigned request" do
    sign_in_as @agent

    get admin_listing_request_path(@unassigned_request)

    assert_response :not_found
  end

  test "owner can assign a request to an active agent" do
    sign_in_as @owner

    patch admin_listing_request_path(@unassigned_request), params: {
      listing_request: {
        assigned_agent_id: @agent.id,
        status: "contacted",
        admin_notes: "Spoke to the owner."
      }
    }

    assert_redirected_to admin_listing_request_path(@unassigned_request)

    @unassigned_request.reload
    assert_equal @agent, @unassigned_request.assigned_agent
    assert_equal "contacted", @unassigned_request.status
    assert_equal "Spoke to the owner.", @unassigned_request.admin_notes
  end

  test "agent cannot change the assigned agent" do
    sign_in_as @agent

    patch admin_listing_request_path(@assigned_request), params: {
      listing_request: {
        assigned_agent_id: @owner.id,
        status: "contacted"
      }
    }

    assert_redirected_to admin_listing_request_path(@assigned_request)

    @assigned_request.reload
    assert_equal @agent, @assigned_request.assigned_agent
    assert_equal "contacted", @assigned_request.status
  end

  test "agent can convert their assigned request into a draft property" do
    sign_in_as @agent

    assert_difference("Property.count", 1) do
      post create_property_admin_listing_request_path(@assigned_request), params: {
        property: {
          title: "Family home in Karen",
          location: "Karen, Nairobi",
          price: 45_000_000,
          description: "Three-bedroom family home."
        }
      }
    end

    @assigned_request.reload
    property = @assigned_request.property

    assert_equal "listed", @assigned_request.status
    assert_not_nil property
    assert_equal "draft", property.status
    assert_equal @agent, property.agent
    assert_redirected_to admin_property_path(property)
  end

  test "request cannot be converted before it is assigned" do
    sign_in_as @owner

    assert_no_difference("Property.count") do
      get new_property_admin_listing_request_path(@unassigned_request)
    end

    assert_redirected_to admin_listing_request_path(@unassigned_request)
  end

  private

  def create_listing_request(attributes = {})
    ListingRequest.create!({
      name: "Amina Owner",
      phone: "0712 345 678",
      email: "amina@example.com",
      kind: "house",
      purpose: "sale",
      location: "Karen, Nairobi",
      price: 45_000_000,
      details: "A family home available for sale."
    }.merge(attributes))
  end
end
