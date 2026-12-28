module Notifications
  # Who is told and how, and whether each outside channel is set up. The in-app alert is always
  # made; this decides which deliveries are made on top of it.
  module Settings
    # SMS costs money, so it goes to the owner only. Agents get the email.
    CHANNELS_BY_ROLE = { "owner" => %w[email sms], "agent" => %w[email] }.freeze

    # A public form can be hit by bots. These caps keep a flood from running up the SMS bill or
    # using up the email quota. Per person, per channel, per hour. The in-app alert is never capped.
    HOURLY_LIMITS = { "email" => 60, "sms" => 20 }.freeze

    CHANNEL_LABELS = { "email" => "Email", "sms" => "SMS" }.freeze

    module_function

    def channels_for(user)
      CHANNELS_BY_ROLE.fetch(user.role, [])
    end

    def hourly_limit(channel)
      HOURLY_LIMITS.fetch(channel)
    end

    # Mail goes out over an HTTP API when RESEND_API_KEY is set (production.rb). Anything other
    # than the untouched default means someone chose a way to send mail. Resend also refuses mail
    # from an address it does not know, so it is not ready until MAIL_FROM names one.
    def email_configured?
      case ActionMailer::Base.delivery_method
      when :smtp then false
      when :resend then ENV["MAIL_FROM"].present?
      else true
      end
    end

    def sms_configured?
      ENV["AT_USERNAME"].present? && ENV["AT_API_KEY"].present?
    end

    def configured?(channel)
      case channel
      when "email" then email_configured?
      when "sms" then sms_configured?
      else false
      end
    end
  end
end
