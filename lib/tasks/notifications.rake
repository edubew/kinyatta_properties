namespace :notifications do
  desc "Queue alerts that never finished sending (for example after the app restarted mid-retry)"
  task retry_pending: :environment do
    count = NotificationDelivery.requeue_overdue

    puts "Queued #{count} pending alert#{"s" unless count == 1} for another try."
  end
end
