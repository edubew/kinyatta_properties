class CreateEnquiries < ActiveRecord::Migration[8.1]
  def change
    create_table :enquiries do |t|
      t.references :property, null: false, foreign_key: true
      t.string :name, null: false
      t.string :phone, null: false
      t.string :email
      t.text   :message
      t.string :status, null: false, default: "pending"

      t.timestamps
    end

    add_index :enquiries, :status
  end
end
