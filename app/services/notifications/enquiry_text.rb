module Notifications
  # The text message is the careful one. It goes over the phone network to a personal number and
  # it quotes things a stranger typed into a public form, so it carries only the name, the phone
  # number and what they asked about (never their message). The name is cut down to plain letters,
  # digits, spaces, apostrophes and hyphens, so there is no way to get a web address, a link
  # shortener or a command into it through the form.
  class EnquiryText
    NAME_LIMIT = 30
    CONTEXT_LIMIT = 45
    LINK_LIKE = %r{\S*(?:https?://|www\.|\w\.(?:com|co|ke|net|org|io|me|ly|app|xyz|link)\b)\S*}i

    def initialize(enquiry)
      @enquiry = enquiry
    end

    def headline
      "New enquiry from #{name}"
    end

    # What they asked about: the listing, or the kind of enquiry when it is a general question.
    def context
      property = enquiry.property
      return "#{property.reference}: #{property.title.squish}" if property

      Enquiry::INTERESTS.fetch(enquiry.interest, "General enquiry")
    end

    def email_subject
      "New enquiry from #{name} (#{context})".truncate(150)
    end

    # One or two text segments. The link comes last and is never cut.
    def sms(url:)
      lead = "#{Notifications::BRAND}: new enquiry from #{plain_name}, #{enquiry.phone}."
      topic = plain(context, CONTEXT_LIMIT)
      [ lead, "#{topic}.", url ].reject(&:blank?).join(" ")
    end

    private

    attr_reader :enquiry

    def name
      enquiry.name.to_s.squish
    end

    # Letters of any alphabet are turned into their nearest ASCII ones first. What cannot be (a
    # name written only in another script) leaves nothing, and the text says "someone" instead.
    # Link-like words are dropped whole before the leftover punctuation goes, so "www.scam.example"
    # disappears rather than turning into one long word.
    def plain_name
      ActiveSupport::Inflector.transliterate(name, "")
        .gsub(LINK_LIKE, "")
        .gsub(/[^A-Za-z0-9 '\-]/, "")
        .squish
        .truncate(NAME_LIMIT, omission: "...")
        .presence || "someone"
    end

    # For text written by staff, such as a listing's title. Plain ASCII keeps a text to one
    # segment (accents and curly quotes switch it to a format that fits less than half as much),
    # with anything link-like removed.
    def plain(text, limit)
      cleaned = ActiveSupport::Inflector.transliterate(text.to_s, "").gsub(LINK_LIKE, "")
      cleaned.gsub(/[^[:print:]]/, "").squish.truncate(limit, omission: "...").presence || "someone"
    end
  end
end
