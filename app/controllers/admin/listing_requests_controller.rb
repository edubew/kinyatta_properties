class Admin::ListingRequestsController < Admin::BaseController
  before_action :set_listing_request, except: :index

  def index
    requests = ListingRequest.visible_to(Current.user)

    @total_count = requests.count
    @status_counts = requests.group(:status).count
    @pending_count = @status_counts.fetch("pending", 0)

    @selected_status =
      ListingRequest.statuses.key?(params[:status]) ? params[:status] : nil

    @query = params[:q].to_s.strip

    @listing_requests = requests
    @listing_requests = @listing_requests.where(status: @selected_status) if @selected_status.present?

    if @query.present?
      reference_id = @query.match(/\ALR-0*(\d+)\z/i)&.captures&.first

      if reference_id
        @listing_requests = @listing_requests.where(id: reference_id)
      else
        search_term = "%#{ActiveRecord::Base.sanitize_sql_like(@query)}%"

        @listing_requests = @listing_requests.where(
          "name ILIKE :term OR phone ILIKE :term OR email ILIKE :term OR location ILIKE :term",
          term: search_term
        )
      end
    end

    @listing_requests = @listing_requests
      .includes(:assigned_agent, :property)
      .order(created_at: :desc)
  end

  def show
    @active_agents = active_agents if Current.user.owner?
  end

  def update
    attributes = listing_request_params

    if @listing_request.listed?
      attributes = attributes.slice(:admin_notes)
    end

    if @listing_request.update(attributes)
      redirect_to admin_listing_request_path(@listing_request),
        notice: "Listing request updated."
    else
      @active_agents = active_agents if Current.user.owner?
      render :show, status: :unprocessable_content
    end
  end

  def new_property
    if @listing_request.listed?
      redirect_to admin_listing_request_path(@listing_request),
        alert: "This request has already been converted into a listing."
      return
    end

    unless @listing_request.assigned_agent
      redirect_to admin_listing_request_path(@listing_request),
        alert: "Assign this request to an agent before creating a listing."
      return
    end

    @property = build_property_from_request
  end

  def create_property
    if @listing_request.listed?
      redirect_to admin_listing_request_path(@listing_request),
        alert: "This request has already been converted into a listing."
      return
    end

    unless @listing_request.assigned_agent
      redirect_to admin_listing_request_path(@listing_request),
        alert: "Assign this request to an agent before creating a listing."
      return
    end

    @property = build_property_from_request
    @property.assign_attributes(property_params)

    converted = false

    ListingRequest.transaction do
      if @property.save
        converted = @listing_request.update(
          property: @property,
          status: :listed
        )
      end

      raise ActiveRecord::Rollback unless converted
    end

    if converted
      redirect_to admin_property_path(@property),
        notice: "Property created as a draft and linked to listing request #{@listing_request.reference}."
    else
      @active_agents = active_agents if Current.user.owner?
      render :new_property, status: :unprocessable_content
    end
  end

  private

  def set_listing_request
    @listing_request = ListingRequest
      .visible_to(Current.user)
      .includes(:assigned_agent, :property)
      .find(params.expect(:id))
  end

  def active_agents
    User.active.where(role: "agent").order(:name)
  end

  def listing_request_params
    fields = %i[status admin_notes]
    fields << :assigned_agent_id if Current.user.owner?

    params.expect(listing_request: fields)
  end

  def property_params
    params.expect(
      property: [
        :title,
        :price,
        :location,
        :description,
        :confirmed_available_on,
        :bedrooms,
        :bathrooms,
        :parking_spaces,
        :floor_area_sqm,
        :land_size,
        :land_size_unit,
        :title_type,
        :road_access,
        :has_water,
        :has_electricity
      ]
    )
  end

  def build_property_from_request
    Property.new(
      title: "#{@listing_request.kind.humanize} in #{@listing_request.location}",
      kind: @listing_request.kind,
      purpose: @listing_request.purpose,
      price: @listing_request.price,
      location: @listing_request.location,
      description: @listing_request.details,
      status: :draft,
      agent: @listing_request.assigned_agent
    )
  end
end
