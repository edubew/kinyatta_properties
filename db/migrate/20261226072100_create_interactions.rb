# The history of a relationship: calls, messages, viewings, notes, and the system entries
# (enquiry received, stage changed, reassigned). Rows are never edited or deleted.
class CreateInteractions < ActiveRecord::Migration[8.1]
  def change
    create_table :interactions do |t|
      t.references :contact, null: false, foreign_key: true
      t.references :user, foreign_key: true
      t.references :enquiry, foreign_key: true
      t.string :kind, null: false
      t.text :body
      t.string :from_stage
      t.string :to_stage
      t.datetime :occurred_at, null: false

      t.timestamps
    end

    add_index :interactions, %i[contact_id occurred_at]
  end
end
