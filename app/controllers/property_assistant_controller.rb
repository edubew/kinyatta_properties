class PropertyAssistantController < ApplicationController
  allow_unauthenticated_access

  rate_limit to: 10, within: 10.minutes, only: :submit

  def search
    properties = Property.published.with_attached_photos.order(updated_at: :desc)
    properties = properties.where(purpose: params[:purpose]) if Property.purposes.key?(params[:purpose].to_s)
    properties = properties.where(kind: params[:kind]) if Property.kinds.key?(params[:kind].to_s)
    properties = properties.where("location ILIKE ?", "%#{ActiveRecord::Base.sanitize_sql_like(params[:location].to_s.strip)}%") if params[:location].present?
    properties = properties.where("price <= ?", params[:budget].to_i) if params[:budget].present? && params[:budget].to_i.positive?
    properties = properties.where("bedrooms >= ?", params[:beds].to_i) if params[:beds].present? && params[:beds].to_i.positive?

    properties = properties.limit(6)

    render json: {
      properties: properties.map { |property|
        {
          id: property.id,
          title: property.title,
          location: property.location,
          kind: property.kind.humanize,
          purpose: property.purpose,
          price: property_price_text(property),
          bedrooms: property.bedrooms,
          bathrooms: property.bathrooms,
          url: property_path(property)
        }
      }
    }
  end

  def agents
    agents = User.active.agent.order(:name)

    render json: {
      agents: agents.map { |agent|
        phone = PropertiesHelper.new.kenyan_international(agent.phone)
        {
          name: agent.name,
          phone: "+#{phone}",
          tel_url: "tel:+#{phone}",
          whatsapp_url: "https://wa.me/#{phone}"
        }
      }
    }
  end

  def submit
    if params[:flow] == "viewing"
      submit_viewing
    elsif params[:flow] == "question"
      submit_question
    else
      render json: { error: "Choose a valid enquiry type." }, status: :unprocessable_content
    end
  end

  private

  def submit_viewing
    property = Property.published.find_by(id: params[:property_id])
    return render json: { error: "Choose a published property." }, status: :unprocessable_content unless property

    message = [
      "Viewing request",
      ("Preferred date: #{params[:preferred_date]}" if params[:preferred_date].present?),
      ("Preferred time: #{params[:preferred_time]}" if params[:preferred_time].present?),
      params[:message].presence
    ].compact.join("\n")

    enquiry = property.enquiries.new(enquiry_params.merge(message: message))

    if enquiry.save
      render json: { success: true, message: "Your viewing request has been sent." }
    else
      render json: { error: enquiry.errors.full_messages.to_sentence }, status: :unprocessable_content
    end
  end

  def submit_question
    enquiry = Enquiry.new(enquiry_params)

    if enquiry.save
      render json: { success: true, message: "Your question has been sent." }
    else
      render json: { error: enquiry.errors.full_messages.to_sentence }, status: :unprocessable_content
    end
  end

  def enquiry_params
    {
      name: params[:name].to_s,
      phone: params[:phone].to_s,
      email: params[:email].presence,
      message: params[:message].to_s
    }
  end

  def property_price_text(property)
    view_context.property_price(property)
  end
end
