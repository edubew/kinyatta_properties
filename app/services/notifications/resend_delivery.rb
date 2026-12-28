module Notifications
  # An Action Mailer delivery method that sends over Resend's HTTP API, because Render's free
  # tier blocks SMTP. Registered as :resend in config/initializers/mail_delivery.rb and switched
  # on in production.rb when RESEND_API_KEY is set. Changing provider means replacing this file.
  class ResendDelivery
    ENDPOINT = "https://api.resend.com/emails".freeze

    def initialize(_settings = {})
    end

    def deliver!(mail)
      response = Http.post(
        ENDPOINT,
        headers: { "Authorization" => "Bearer #{api_key}" },
        json: payload(mail)
      )

      case response.status
      when 200..299
        mail.header["X-Provider-Reference"] = response.json["id"].to_s
      when 429, 500..599
        raise TemporaryError, "Resend answered #{response.status}: #{reason(response)}"
      else
        raise PermanentError, "Resend refused the email (#{response.status}): #{reason(response)}"
      end
    rescue Http::NetworkError => error
      raise TemporaryError, "Could not reach Resend. #{error.message}"
    end

    private

    def api_key
      ENV["RESEND_API_KEY"].presence || raise(PermanentError, "RESEND_API_KEY is not set.")
    end

    def payload(mail)
      {
        from: sender(mail),
        to: Array(mail.to),
        subject: mail.subject.to_s,
        html: body_of(mail, "text/html"),
        text: body_of(mail, "text/plain")
      }.compact
    end

    # "LEUK Properties <name@domain>" as written in ApplicationMailer, not just the address.
    def sender(mail)
      field = mail[:from]
      field.respond_to?(:formatted) ? Array(field.formatted).first.to_s : field.to_s
    end

    def body_of(mail, mime_type)
      part = mail.mime_type == mime_type ? mail : mail.parts.find { |candidate| candidate.mime_type == mime_type }
      part&.body&.decoded&.dup&.force_encoding(Encoding::UTF_8)
    end

    def reason(response)
      (response.json["message"].presence || response.body).to_s.squish.truncate(200)
    end
  end
end
