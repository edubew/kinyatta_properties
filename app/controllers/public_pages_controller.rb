class PublicPagesController < ApplicationController
  allow_unauthenticated_access

  def about
  end

  def contact
    # The empty search page links here with the visitor's filters, so they do not start again.
    @enquiry = Enquiry.new(Enquiry.brief_from_search(request.query_parameters))
  end

  def faqs
  end
end
