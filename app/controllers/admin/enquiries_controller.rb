class Admin::EnquiriesController < Admin::BaseController
  before_action :set_enquiry, only: %i[show update save_contact link_contact]

  def index
    visible_enquiries = Enquiry.visible_to(Current.user)

    @total_count = visible_enquiries.count
    @status_counts = visible_enquiries.group(:status).count

    @selected_status = params[:status].to_s
    unless Enquiry.statuses.value?(@selected_status)
      @selected_status = ""
    end

    @search_query = params[:q].to_s.strip

    enquiries = visible_enquiries.includes(:property).left_joins(:property)

    if @search_query.present?
      query = "%#{ActiveRecord::Base.sanitize_sql_like(@search_query)}%"
      reference_id = @search_query.match(/\AREF-(\d+)\z/i)&.captures&.first&.to_i

      search_conditions = <<~SQL.squish
        enquiries.name ILIKE :query
        OR enquiries.phone ILIKE :query
        OR enquiries.email ILIKE :query
        OR properties.title ILIKE :query
        OR properties.location ILIKE :query
      SQL

      if reference_id.present?
        search_conditions = "(#{search_conditions}) OR properties.id = :reference_id"
      end

      enquiries = enquiries.where(
        search_conditions,
        query: query,
        reference_id: reference_id
      )
    end

    if @selected_status.present?
      enquiries = enquiries.where(status: @selected_status)
    end

    @enquiries = enquiries.order(created_at: :desc)
  end

  def show
    Notification.mark_read_for(Current.user, @enquiry)

    if Current.user.owner?
      @alerts = Notification.where(subject: @enquiry).includes(:recipient, :deliveries).order(:id)
    end

    @contacts = Contact.visible_to(Current.user).order(:name)

    @linked_contact = if @enquiry.contact_id.present?
      @contacts.find { |contact| contact.id == @enquiry.contact_id }
    end
  end

  def update
    if @enquiry.update(params.expect(enquiry: [ :status ]))
      redirect_to admin_enquiry_path(@enquiry),
        notice: "Marked as #{@enquiry.status_label.downcase}."
    else
      redirect_to admin_enquiry_path(@enquiry),
        alert: "That status could not be saved."
    end
  end

  def save_contact
    if @enquiry.contact_id.present?
      redirect_to admin_enquiry_path(@enquiry),
        notice: "This enquiry is already linked to a contact."
      return
    end

    candidate = Current.user.contacts.build(
      name: @enquiry.name,
      phone: @enquiry.phone,
      email: @enquiry.email,
      contact_type: @enquiry.suggested_contact_type,
      source: "website",
      notes: @enquiry.message
    )

    existing_contact = Contact.visible_to(Current.user)
      .find_by(phone: candidate.phone)

    contact = existing_contact || candidate

    Contact.transaction do
      candidate.save! unless existing_contact

      @enquiry.update!(contact: contact)
      contact.log_enquiry!(@enquiry)
    end

    redirect_to admin_contact_path(contact),
      notice: existing_contact.present? ?
        "Existing contact linked to this enquiry." :
        "Enquiry saved as a new contact."

  rescue ActiveRecord::RecordInvalid => error
    redirect_to admin_enquiry_path(@enquiry),
      alert: error.record.errors.full_messages.join(", ")
  end

  def link_contact
    contact = if params[:contact_id].present?
      Contact.visible_to(Current.user).find(params[:contact_id])
    end

    Enquiry.transaction do
      @enquiry.update!(contact: contact)
      contact&.log_enquiry!(@enquiry)
    end

    redirect_to admin_enquiry_path(@enquiry),
      notice: contact.present? ? "Contact linked." : "Contact unlinked."
  end

  private

  def set_enquiry
    @enquiry = Enquiry.visible_to(Current.user).find(params.expect(:id))
  end
end
