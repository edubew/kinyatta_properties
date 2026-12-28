class ApplicationMailer < ActionMailer::Base
  default from: -> { ENV["MAIL_FROM"].presence || "from@example.com" }
  layout "mailer"
end
