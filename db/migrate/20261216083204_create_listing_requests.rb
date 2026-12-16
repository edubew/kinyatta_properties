class CreateListingRequests < ActiveRecord::Migration[8.1]
  def change
    create_table :listing_requests do |t|
      t.string :name, null: false
      t.string :phone, null: false
      t.string :email

      t.string :kind, null: false
      t.string :purpose, null: false, default: "sale"

      t.string :location, null: false
      t.bigint :price
      t.text :details

      t.string :status, null: false, default: "pending"
      t.text :admin_notes

      t.references :assigned_agent,
        null: true,
        foreign_key: { to_table: :users }

      t.references :property,
        null: true,
        foreign_key: true,
        index: { unique: true }

      t.timestamps
    end

    add_index :listing_requests, [ :status, :created_at ]
  end
end
