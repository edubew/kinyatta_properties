class AllowGeneralEnquiries < ActiveRecord::Migration[8.1]
  def change
    change_column_null :enquiries, :property_id, true
  end
end
