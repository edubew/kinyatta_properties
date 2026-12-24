# Each column holds the date a check was completed. NULL means it has not been done,
# and the public listing page says exactly that. Nothing is shown as checked by default.
class AddVerificationChecksToProperties < ActiveRecord::Migration[8.1]
  def change
    add_column :properties, :title_searched_on, :date
    add_column :properties, :site_visited_on, :date
    add_column :properties, :seller_verified_on, :date
  end
end
