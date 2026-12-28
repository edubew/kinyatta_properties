# Preview all emails at http://localhost:3000/rails/mailers/notifications_mailer
class NotificationsMailerPreview < ActionMailer::Preview
  # Preview this email at http://localhost:3000/rails/mailers/notifications_mailer/new_enquiry
  def new_enquiry
    enquiry = Enquiry.order(:id).last
    recipient = User.owner.first
    notification = Notification.new(recipient: recipient, kind: "new_enquiry", subject: enquiry)

    NotificationsMailer.new_enquiry(notification)
  end
end
