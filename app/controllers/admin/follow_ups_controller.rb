class Admin::FollowUpsController < Admin::BaseController
  before_action :set_follow_up, only: %i[edit update complete]

  def index
    follow_ups = FollowUp.visible_to(Current.user)
      .includes(:contact, enquiry: :property)

    @overdue_follow_ups = follow_ups.overdue.order(:due_on)
    @upcoming_follow_ups = follow_ups.upcoming.order(:due_on)
    @completed_follow_ups = follow_ups.completed
      .order(completed_at: :desc)
      .limit(20)

    @pending_count = follow_ups.pending.count
    @overdue_count = follow_ups.overdue.count
    @completed_count = follow_ups.completed.count
  end

  def new
    @follow_up = FollowUp.new(due_on: Date.current + 1.day)

    if params[:contact_id].present?
      @follow_up.contact =
        Contact.visible_to(Current.user).find(params[:contact_id])
    end

    if params[:enquiry_id].present?
      @follow_up.enquiry =
        Enquiry.visible_to(Current.user).find(params[:enquiry_id])

      @follow_up.contact ||= @follow_up.enquiry.contact
    end

    load_form_options
  end

  def create
    @follow_up = FollowUp.new
    assign_follow_up_attributes

    if @follow_up.save
      redirect_to admin_follow_ups_path,
        notice: "Follow-up scheduled."
    else
      load_form_options
      render :new, status: :unprocessable_content
    end
  end

  def edit
    load_form_options
  end

  def update
    assign_follow_up_attributes

    if @follow_up.save
      redirect_to admin_follow_ups_path,
        notice: "Follow-up updated."
    else
      load_form_options
      render :edit, status: :unprocessable_content
    end
  end

  def complete
    @follow_up.update!(status: "completed")

    redirect_to admin_follow_ups_path,
      notice: "Follow-up marked as completed."
  end

  private

  def set_follow_up
    @follow_up = FollowUp.visible_to(Current.user)
      .find(params.expect(:id))
  end

  def assign_follow_up_attributes
    attributes = follow_up_params

    contact = Contact.visible_to(Current.user)
      .find(attributes[:contact_id])

    enquiry = if attributes[:enquiry_id].present?
      Enquiry.visible_to(Current.user).find(attributes[:enquiry_id])
    end

    @follow_up.assign_attributes(
      attributes.except(:contact_id, :enquiry_id)
    )

    @follow_up.contact = contact
    @follow_up.enquiry = enquiry
  end

  def follow_up_params
    params.expect(follow_up: [
      :title,
      :notes,
      :due_on,
      :contact_id,
      :enquiry_id
    ])
  end

  def load_form_options
    @contacts = Contact.visible_to(Current.user).order(:name)

    visible_contact_ids = Contact.visible_to(Current.user).select(:id)

    @enquiries = Enquiry.visible_to(Current.user)
      .where(contact_id: visible_contact_ids)
      .includes(:contact, :property)
      .order(created_at: :desc)
  end
end
