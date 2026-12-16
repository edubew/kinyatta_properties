class CreateContactsAndFollowUps < ActiveRecord::Migration[8.1]
  def change
    create_table :contacts do |t|
      t.references :agent,
      null: false,
      foreign_key: { to_table: :users },
      index: false

      t.string :name, null: false
      t.string :phone, null: false
      t.string :email
      t.string :contact_type, null: false, default: "buyer"
      t.text :notes

      t.timestamps
    end

    add_index :contacts, [ :agent_id, :phone ], unique: true

    add_reference :enquiries, :contact,
      null: true,
      foreign_key: true

    create_table :follow_ups do |t|
      t.references :contact, null: false, foreign_key: true
      t.references :enquiry, null: true, foreign_key: true

      t.string :title, null: false
      t.text :notes
      t.date :due_on, null: false
      t.string :status, null: false, default: "pending"
      t.datetime :completed_at

      t.timestamps
    end

    add_index :follow_ups, [ :contact_id, :status ]
    add_index :follow_ups, [ :due_on, :status ]
  end
end
