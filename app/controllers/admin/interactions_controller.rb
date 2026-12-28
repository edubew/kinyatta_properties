# Logs a call, message, viewing or note against a contact. Entries are never edited or deleted.
class Admin::InteractionsController < Admin::BaseController
  def create
    contact = Contact.visible_to(Current.user).find(params[:contact_id])
    attributes = params.expect(interaction: [ :kind, :body ])

    interaction = contact.interactions.build(
      kind: attributes[:kind].presence_in(Interaction::LOGGABLE_KINDS),
      body: attributes[:body],
      user: Current.user
    )

    if interaction.save
      redirect_to admin_contact_path(contact, anchor: "activity"), notice: "Activity logged."
    else
      redirect_to admin_contact_path(contact, anchor: "activity"),
        alert: interaction.errors.full_messages.to_sentence
    end
  end
end
