class Admin::DashboardController < Admin::BaseController
  def show
    @published_count = Property.published.count
    @draft_count = Property.draft.count
    @pending_count = Enquiry.pending.count
    @recent_enquiries = Enquiry.includes(:property).order(created_at: :desc).limit(5)
  end
end
