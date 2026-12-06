class Admin::EnquiriesController < Admin::BaseController
  before_action :set_enquiry, only: %i[show update]

  def index
    @enquiries = Enquiry.visible_to(Current.user).includes(:property).order(created_at: :desc)
  end

  def show
  end

  def update
    if @enquiry.update(params.expect(enquiry: [ :status ]))
      redirect_to admin_enquiry_path(@enquiry), notice: "Marked as #{@enquiry.status_label.downcase}."
    else
      redirect_to admin_enquiry_path(@enquiry), alert: "That status could not be saved."
    end
  end

  private

  def set_enquiry
    @enquiry = Enquiry.visible_to(Current.user).find(params.expect(:id))
  end
end
