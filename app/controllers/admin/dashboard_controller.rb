class Admin::DashboardController < Admin::BaseController
  def show
    listings = Property.visible_to(Current.user)
    enquiries = Enquiry.visible_to(Current.user)

    # Property overview
    @published_by_kind = listings.published.group(:kind).count
    @published_count = @published_by_kind.values.sum
    @draft_count = listings.draft.count
    @archived_count = listings.archived.count

    # Enquiry overview
    @enquiry_counts = enquiries.group(:status).count
    @pending_count = @enquiries_counts.fetch("pending", 0)
    @enquiry_total = @enquiry_counts.values.sum

    # Recent business activity
    @recent_enquiries = enquiries
      .includes(:property)
      .order(created_at: :desc)
      .limit(5)

    @recent_listings = listings
      .with_attached_photos
      .order(updated_at: :desc)
      .limit(4)
  end
end
