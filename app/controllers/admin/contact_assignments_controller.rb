# Hands a contact to another team member. Only the owner can do this.
class Admin::ContactAssignmentsController < Admin::BaseController
  before_action :require_owner

  def update
    contact = Contact.find(params[:contact_id])
    agent = User.active.find(params.expect(:agent_id))

    contact.reassign_to!(agent, by: Current.user)

    redirect_to admin_contact_path(contact), notice: "#{contact.name} is assigned to #{agent.name}."
  rescue ActiveRecord::RecordInvalid => error
    redirect_to admin_contact_path(params[:contact_id]), alert: error.record.errors.full_messages.to_sentence
  end
end
