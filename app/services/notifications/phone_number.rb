module Notifications
  # SMS providers want international format. People type 0712 345 678, 254712345678 or
  # +254712345678, and User#phone keeps only digits and a leading plus.
  module PhoneNumber
    KENYA = "254".freeze

    module_function

    # Returns "+254712345678" style numbers, or nil when the number cannot be made one.
    def e164(raw)
      number = raw.to_s.gsub(/[^\d+]/, "")

      case number
      when /\A\+[1-9]\d{8,14}\z/ then number
      when /\A0(\d{9})\z/ then "+#{KENYA}#{Regexp.last_match(1)}"
      when /\A#{KENYA}(\d{9})\z/ then "+#{KENYA}#{Regexp.last_match(1)}"
      when /\A([17]\d{8})\z/ then "+#{KENYA}#{Regexp.last_match(1)}"
      end
    end
  end
end
