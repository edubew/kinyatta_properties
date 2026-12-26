# Moves a contact along the pipeline: to another stage, to client, or to lost with a reason.
# The move and its entry in the contact's history are saved together or not at all.
class Admin::ContactStagesController < Admin::BaseController
  def update
    contact = Contact.visible_to(Current.user).find(params[:contact_id])
    stage = params[:stage].to_s

    unless Contact::STAGES.key?(stage)
      return redirect_to admin_contact_path(contact), alert: "That stage does not exist."
    end

    if contact.stage == stage
      return redirect_to admin_contact_path(contact), notice: "Already at #{Contact::STAGES.fetch(stage)}."
    end

    contact.move_to_stage!(
      stage,
      by: Current.user,
      lost_reason: params[:lost_reason].to_s,
      note: params[:note].to_s
    )

    redirect_to admin_contact_path(contact), notice: notice_for(contact)
  rescue ActiveRecord::RecordInvalid => error
    redirect_to admin_contact_path(params[:contact_id]), alert: error.record.errors.full_messages.to_sentence
  end

  private

  def notice_for(contact)
    case contact.stage
    when "client" then "#{contact.name} is now a client."
    when "lost" then "#{contact.name} was marked as lost."
    else "Moved to #{contact.stage_label.downcase}."
    end
  end
end
