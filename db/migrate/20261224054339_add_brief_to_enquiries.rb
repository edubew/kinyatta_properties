# The optional brief on the contact form: what the person wants, so the advisor can call back
# with options instead of questions. Every column is nullable. `interest` also fixes the
# "I am interested in" dropdown, which used to be discarded on submit.
class AddBriefToEnquiries < ActiveRecord::Migration[8.1]
  def change
    add_column :enquiries, :interest, :string
    add_column :enquiries, :property_kind, :string
    add_column :enquiries, :areas, :string
    add_column :enquiries, :budget, :string
    add_column :enquiries, :min_bedrooms, :integer
    add_column :enquiries, :timeline, :string
  end
end
