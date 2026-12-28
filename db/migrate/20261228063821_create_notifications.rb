# One alert for one person about one thing (today: a new enquiry). It is both what shows in the
# notification feed and the parent of the email and SMS deliveries sent for it.
class CreateNotifications < ActiveRecord::Migration[8.1]
  def change
    create_table :notifications do |t|
      t.references :recipient, null: false, foreign_key: { to_table: :users }, index: false
      t.string :kind, null: false
      t.string :subject_type, null: false
      t.bigint :subject_id, null: false
      t.datetime :read_at

      t.timestamps
    end

    # One alert per person per thing, so a retried job cannot tell someone twice.
    add_index :notifications, %i[recipient_id kind subject_type subject_id],
      unique: true, name: "index_notifications_on_recipient_and_subject"
    add_index :notifications, %i[subject_type subject_id]
  end
end
