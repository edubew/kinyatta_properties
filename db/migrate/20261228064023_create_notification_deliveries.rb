# What happened when we tried to reach someone by email or SMS about a notification. A row is
# created per channel and updated as the attempt moves from pending to sent, failed or skipped,
# so "did they get it?" has an answer.
class CreateNotificationDeliveries < ActiveRecord::Migration[8.1]
  def change
    create_table :notification_deliveries do |t|
      t.references :notification, null: false, foreign_key: true, index: false
      t.string :channel, null: false
      t.string :status, null: false, default: "pending"
      t.integer :attempts, null: false, default: 0
      t.string :destination
      t.string :provider_reference
      t.text :detail
      t.datetime :sent_at
      t.datetime :claimed_at # set while a worker is making the attempt, so two never do at once

      t.timestamps
    end

    add_index :notification_deliveries, %i[notification_id channel], unique: true
    add_index :notification_deliveries, %i[status created_at]
  end
end
