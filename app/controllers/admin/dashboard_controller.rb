class Admin::DashboardController < Admin::BaseController
  def show
    listings = Property.visible_to(Current.user)
    enquiries = Enquiry.visible_to(Current.user)

    @published_count = listings.published.count
    @draft_count = listings.draft.count
    @pending_count = enquiries.pending.count
    @recent_enquiries = enquiries.includes(:property).order(created_at: :desc).limit(5)
  end
end
