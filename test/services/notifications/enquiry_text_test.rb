require "test_helper"

class Notifications::EnquiryTextTest < ActiveSupport::TestCase
  URL = "https://crm.example.test/admin/enquiries/42".freeze

  def text_for(**attributes)
    defaults = { name: "Jane Wanjiru", phone: "0712345678", property: properties(:sample_house) }
    Notifications::EnquiryText.new(Enquiry.new(defaults.merge(attributes)))
  end

  test "names the person and the listing they asked about" do
    text = text_for

    assert_equal "New enquiry from Jane Wanjiru", text.headline
    assert_equal "#{properties(:sample_house).reference}: SAMPLE 3-bedroom house", text.context
    assert_includes text.email_subject, "Jane Wanjiru"
  end

  test "describes a general enquiry by what the person wants" do
    assert_equal "General enquiry", text_for(property: nil).context
    assert_equal Enquiry::INTERESTS["buy"], text_for(property: nil, interest: "buy").context
  end

  test "the email subject cannot be split across lines" do
    subject = text_for(name: "Jane\r\nBcc: someone@example.com").email_subject

    assert_not_includes subject, "\n"
    assert_not_includes subject, "\r"
  end

  test "the text message carries the name, the number, the topic and the link" do
    sms = text_for.sms(url: URL)

    assert_match(/\ALEUK: new enquiry from Jane Wanjiru, 0712345678\./, sms)
    assert_includes sms, "SAMPLE 3-bedroom house"
    assert sms.end_with?(URL)
  end

  test "the text message never quotes what the person wrote" do
    sms = text_for(message: "SECRET-WORDS about my budget").sms(url: URL)

    assert_not_includes sms, "SECRET-WORDS"
  end

  test "web addresses typed into the name are removed from the text message" do
    sms = text_for(name: "Win a prize www.scam.example click http://bad.example now").sms(url: URL)

    assert_not_includes sms, "scam"
    assert_not_includes sms, "bad.example"
    assert_includes sms, "Win a prize click now"
    assert sms.end_with?(URL)
  end

  test "nothing in the name can work as a link, whatever the address ends in" do
    [ "evil.shop", "goo.gl/abc", "bit.ly/x1", "192.168.0.1", "a@b.co", "x.example/pay", "hxxp://nope" ].each do |trick|
      sms = text_for(name: "Jane #{trick} Wanjiru").sms(url: URL)
      name_part = sms[/from (.*?), 0712345678/, 1]

      assert_not_nil name_part, "the name should still be in the text for #{trick}"
      assert_match(/\A[A-Za-z0-9 '\-]+\z/, name_part, "name for #{trick}: #{name_part}")
      assert_not_includes sms.delete_suffix(URL), "/", "slash left over for #{trick}"
    end
  end

  test "a name with nothing usable in it becomes someone" do
    assert_includes text_for(name: "!!! ???").sms(url: URL), "from someone, 0712345678"
    assert_includes text_for(name: "\u5C71\u7530").sms(url: URL), "from someone, 0712345678"
  end

  test "apostrophes and hyphens in names are kept" do
    assert_includes text_for(name: "Mary-Anne O'Neil").sms(url: URL), "from Mary-Anne O'Neil,"
  end

  test "the text message is plain ASCII" do
    sms = text_for(name: "Zoë Njeri").sms(url: URL)

    assert_predicate sms, :ascii_only?
    assert_includes sms, "Zoe Njeri"
  end

  test "a very long name is cut short" do
    sms = text_for(name: "A" * 100).sms(url: URL)

    assert_operator sms.length, :<, 200
    assert sms.end_with?(URL)
  end
end
