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
    @pending_count = @enquiry_counts.fetch("pending", 0)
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

    # Lead pipeline
    contacts = Contact.visible_to(Current.user)
    @stage_counts = contacts.group(:stage).count
    @stale_contact_count = contacts.stale.count

    listing_requests = ListingRequest.visible_to(Current.user)

    @listing_request_pending_count = listing_requests.pending.count

    @recent_listing_requests = listing_requests
      .includes(:assigned_agent)
      .order(created_at: :desc)
      .limit(5)
  end
end
