class CreateProperties < ActiveRecord::Migration[8.1]
  def change
    create_table :properties do |t|
      # Every listing
      t.string :title, null: false
      t.string :kind, null: false
      t.string :status, null: false, default: "draft"
      t.string :purpose, null: false, default: "sale"
      t.bigint :price
      t.string :location, null: false
      t.text   :description
      t.date   :confirmed_available_on

      # Homes(houses and apartments)
      t.integer :bedrooms
      t.integer :bathrooms
      t.integer :parking_spaces
      t.integer :floor_area_sqm

      # Land
      t.decimal :land_size, precision: 10, scale: 3
      t.string  :land_size_unit
      t.string  :title_type
      t.string  :road_access
      t.boolean :has_water
      t.boolean :has_electricity

      t.timestamps
    end

    add_index :properties, :status
    add_index :properties, :kind
  end
end
