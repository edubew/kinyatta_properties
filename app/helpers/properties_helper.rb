module PropertiesHelper
  LAND_UNIT_WORDS = { "acres" => "acre", "hectares" => "hectare", "plots_50*100" => "plot" }.freeze

  # True once the visitor has used the search form, so an empty result can say so.
  def searching?
    Enquiry::SEARCH_FILTERS.any? { |filter| params[filter].present? }
  end

  # The contact form, carrying the visitor's current search filters with it.
  def brief_path_for_search
    contact_path(request.query_parameters.slice(*Enquiry::SEARCH_FILTERS).compact_blank.to_h.symbolize_keys)
  end

  def property_price(property)
    return "Price on request" if property.price.blank?

    number_to_currency(property.price, unit: "KES", precision: 0, delimiter: ",")
  end

  def property_land_size(property)
    return if property.land_size.blank?

    size = number_with_precision(property.land_size, precision: 3, strip_insignificant_zeros: true)
    text = pluralize(size, LAND_UNIT_WORDS.fetch(property.land_size_unit, "unit"))
    property.land_size_unit == "plots_50*100" ? "#{text} (50 * 100 ft)" : text
  end

  def yes_no_unknown(value)
    case value
    when true then "Yes"
    when false then "No"
    else "Not stated"
    end
  end

  def kenyan_international(phone)
    digits = phone.to_s.gsub(/\D/, "")
    return if digits.blank?

    digits.start_with?("0") ? "254#{digits.delete_prefix("0")}" : digits
  end

  def agent_phone_digits(property)
    kenyan_international(property.agent.phone)
  end

  def property_whatsapp_url(property)
    phone = agent_phone_digits(property)
    return if phone.nil?

    text = "Hello, I'm interested in #{property.reference}: #{property.title}. Is it still available?"
    "https://wa.me/#{phone}?text=#{ERB::Util.url_encode(text)}"
  end

  def agent_tel_url(property)
    phone = agent_phone_digits(property)
    return if phone.nil?

    "tel:+#{phone}"
  end

  def property_summary(property)
  parts =
    if property.land?
      [ property_land_size(property), Property::TITLE_TYPES[property.title_type] ]
    else
      [
        property.bedrooms && pluralize(property.bedrooms, "bedroom"),
        property.bathrooms && pluralize(property.bathrooms, "bathroom")
      ]
    end

  parts.compact.join(" · ")
end
end
