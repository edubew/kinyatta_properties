require "test_helper"

class Notifications::PhoneNumberTest < ActiveSupport::TestCase
  test "turns a local Kenyan number into international format" do
    assert_equal "+254712345678", Notifications::PhoneNumber.e164("0712345678")
    assert_equal "+254112345678", Notifications::PhoneNumber.e164("0112345678")
  end

  test "accepts numbers that already carry the country code" do
    assert_equal "+254712345678", Notifications::PhoneNumber.e164("254712345678")
    assert_equal "+254712345678", Notifications::PhoneNumber.e164("+254712345678")
    assert_equal "+254712345678", Notifications::PhoneNumber.e164("712345678")
  end

  test "ignores spaces and punctuation people type" do
    assert_equal "+254712345678", Notifications::PhoneNumber.e164("0712 345-678")
  end

  test "keeps a number from another country" do
    assert_equal "+447911123456", Notifications::PhoneNumber.e164("+447911123456")
  end

  test "gives nothing for a number it cannot make sense of" do
    [ nil, "", "12345", "07123", "+0712345678", "0812345678901234" ].each do |raw|
      assert_nil Notifications::PhoneNumber.e164(raw), "expected #{raw.inspect} to be rejected"
    end
  end
end
