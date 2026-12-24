class Admin::PropertiesController < Admin::BaseController
  before_action :set_property, only: %i[show edit update]


  def index
    listings = Property.visible_to(Current.user)

    # Inventory statistics
    @total_count = listings.count
    @kind_counts = listings.group(:kind).count
    @status_counts = listings.group(:status).count

    @published_count = @status_counts.fetch("published", 0)
    @draft_count = @status_counts.fetch("draft", 0)
    @archived_count = @status_counts.fetch("archived", 0)

    # Validate incoming filters against existing enums
    @selected_kind = Property.kinds.key?(params[:kind]) ? params[:kind] : nil
    @selected_status = Property.statuses.key?(params[:status]) ? params[:status] : nil

    # Apply filters without changing authorization scope
    @properties = listings

    @properties = @properties.where(kind: @selected_kind) if @selected_kind.present?
    @properties = @properties.where(status: @selected_status) if @selected_status.present?

    @properties = @properties
      .with_attached_photos
      .includes(:agent)
      .order(updated_at: :desc)
  end


  def show
  end

  def new
    @property = Property.new(kind: params[:kind] == "land" ? "land" : "house", agent: Current.user)
  end

  def create
    @property = Property.new(property_params)
    @property.agent ||= Current.user

    if @property.save
      redirect_to admin_property_path(@property), notice: "Listing saved."
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
  end

  def update
    if @property.update(property_params)
      redirect_to admin_property_path(@property), notice: "Listing updated."
    else
      render :edit, status: :unprocessable_content
    end
  end

  private

  def set_property
    @property = Property.visible_to(Current.user).find(params.expect(:id))
  end

  def property_params
    fields = [
      :title, :kind, :status, :price, :location, :description, :confirmed_available_on,
      :title_searched_on, :site_visited_on, :seller_verified_on,
      :bedrooms, :bathrooms, :parking_spaces, :floor_area_sqm,
      :land_size, :land_size_unit, :title_type, :road_access, :has_water, :has_electricity
    ]
    fields << :agent_id if Current.user.owner?

    params.expect(property: [ *fields, { photos: [] } ])
  end
end
