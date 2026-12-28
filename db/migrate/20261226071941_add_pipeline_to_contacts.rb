# Turns a contact into something that can be worked as a lead: where it came from, where it is
# in the sales conversation, and when that last changed. Existing contacts start as new leads
# from an unknown source ("other") until an agent says otherwise.
class AddPipelineToContacts < ActiveRecord::Migration[8.1]
  def change
    add_column :contacts, :stage, :string, null: false, default: "new_lead"
    add_column :contacts, :source, :string, null: false, default: "other"
    add_column :contacts, :lost_reason, :string
    add_column :contacts, :stage_changed_at, :datetime
    add_column :contacts, :converted_at, :datetime

    add_index :contacts, :stage
  end
end
