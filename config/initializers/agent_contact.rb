# The phone number behind the public Call and WhatsApp buttons.
# Set AGENT_PHONE in the environment, e.g. 0712345678 or 254712345678.
# If it is not set, the buttons are hidden rather than pointing at a made-up number.
Rails.application.config.x.agent_phone = ENV["AGENT_PHONE"]
