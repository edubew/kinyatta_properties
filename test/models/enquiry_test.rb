require "test_helper"

class EnquiryTest < ActiveSupport::TestCase
  test "cleans up the phone number" do
    enquiry = properties(:sample_house).enquiries.new(name: "Test", phone: "0712345678")

    assert_equal "0712345678", enquiry.phone
  end

  test "rejects a phone number that is too short" do
    enquiry = properties(:sample_house).enquiries.new(name: "Test", phone: "07123456")

    assert_not enquiry.valid?
  end

  test "starts as pending" do
    assert_equal "pending", Enquiry.new.status
  end
end
