module PropertiesHelper
  LAND_UNIT_WORDS = { "acres" => "acre", "hectares" => "hectare", "plots_50*100" => "plot" }.freeze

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
end
