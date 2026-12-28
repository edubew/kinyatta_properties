class Admin::ContactsController < Admin::BaseController
  before_action :set_contact, only: %i[show edit update]

  def index
    contacts = Contact.visible_to(Current.user)

    @search_query = params[:q].to_s.strip
    @selected_type = params[:contact_type].to_s
    @selected_stage = params[:stage].to_s

    if @search_query.present?
      query = "%#{ActiveRecord::Base.sanitize_sql_like(@search_query)}%"

      contacts = contacts.where(
        "contacts.name ILIKE :query OR contacts.phone ILIKE :query OR contacts.email ILIKE :query",
        query: query
      )
    end

    if Contact.contact_types.values.include?(@selected_type)
      contacts = contacts.where(contact_type: @selected_type)
    else
      @selected_type = ""
    end

    if Contact::STAGES.key?(@selected_stage)
      contacts = contacts.where(stage: @selected_stage)
    else
      @selected_stage = ""
    end

    @contacts = contacts.includes(:agent, :follow_ups).order(:name)

    visible_contacts = Contact.visible_to(Current.user)
    @total_count = visible_contacts.count
    @type_counts = visible_contacts.group(:contact_type).count
  end

  def show
    @enquiries = Enquiry.visible_to(Current.user)
      .where(contact: @contact)
      .includes(:property)
      .order(created_at: :desc)

    @interactions = @contact.interactions.includes(:user).newest_first
    @team = User.active.order(:name) if Current.user.owner?
  end

  def new
    @contact = Current.user.contacts.build(source: "phone_call")
  end

  def create
    @contact = Current.user.contacts.build(contact_params)

    if @contact.save
      redirect_to admin_contact_path(@contact),
        notice: "Contact added successfully."
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
  end

  def update
    if @contact.update(contact_params)
      redirect_to admin_contact_path(@contact),
        notice: "Contact details updated."
    else
      render :edit, status: :unprocessable_content
    end
  end

  private

  def set_contact
    @contact = Contact.visible_to(Current.user).find(params.expect(:id))
  end

  def contact_params
    params.expect(contact: [
      :name,
      :phone,
      :email,
      :contact_type,
      :source,
      :notes
    ])
  end
end
