module SiteHelper
  # The agency's public phone number, set with PUBLIC_PHONE (for example
  # "+254 712 345 678"). Returns nil while it is blank, so layouts can fall back
  # to a contact link instead of showing a dead number.
  def site_phone
    display = ENV["PUBLIC_PHONE"].to_s.strip
    digits = kenyan_international(display)
    return if digits.blank?

    { display: display, href: "tel:+#{digits}" }
  end
end
