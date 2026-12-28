class NotificationsMailer < ApplicationMailer
  def new_enquiry(notification)
    @enquiry = notification.subject
    @text = Notifications::EnquiryText.new(@enquiry)

    mail to: notification.recipient.email_address, subject: @text.email_subject
  end
end
