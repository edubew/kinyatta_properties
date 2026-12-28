require "test_helper"

class NotificationsMailerTest < ActionMailer::TestCase
  setup do
    @enquiry = Enquiry.create!(
      property: properties(:sample_house), name: "SAMPLE Caller", phone: "0712345678",
      email: "caller@example.com", message: "Is it still available?\nCan I view on Saturday?",
      interest: "buy", budget: "up_to_50m"
    )
    @notification = Notification.create!(recipient: users(:agent), kind: "new_enquiry", subject: @enquiry)
  end

  test "goes to the person being alerted" do
    email = NotificationsMailer.new_enquiry(@notification)

    assert_emails 1 do
      email.deliver_now
    end

    assert_equal [ users(:agent).email_address ], email.to
    assert_includes email.subject, "SAMPLE Caller"
  end

  test "says who asked, what about, how to reach them and links to the CRM in both versions" do
    email = NotificationsMailer.new_enquiry(@notification)
    link = "http://example.com/admin/enquiries/#{@enquiry.id}"

    [ email.html_part, email.text_part ].each do |part|
      body = part.body.to_s

      assert_includes body, "SAMPLE Caller"
      assert_includes body, properties(:sample_house).reference
      assert_includes body, "0712345678"
      assert_includes body, "caller@example.com"
      assert_includes body, Enquiry::INTERESTS["buy"]
      assert_includes body, "Can I view on Saturday?"
      assert_includes body, link
    end
  end

  test "text someone typed cannot inject markup into the email" do
    @enquiry.update!(name: "<script>alert(1)</script>", message: "<img src=x onerror=alert(1)>")

    html = NotificationsMailer.new_enquiry(@notification).html_part.body.to_s

    assert_not_includes html, "<script>"
    assert_not_includes html, "<img"
    assert_includes html, "&lt;img src=x"
  end

  test "a long message is cut so the email stays readable" do
    @enquiry.update!(message: "word " * 400)

    text = NotificationsMailer.new_enquiry(@notification).text_part.body.to_s

    assert_operator text.length, :<, 1200
  end
end
