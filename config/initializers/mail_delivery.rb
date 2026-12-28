# Registers the :resend delivery method (see Notifications::ResendDelivery). Done in to_prepare
# because the class lives in app/ and can be reloaded in development.
Rails.application.config.to_prepare do
  ActionMailer::Base.add_delivery_method :resend, Notifications::ResendDelivery
end
