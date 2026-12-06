require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "cleans up the phone number and the email address" do
    user = User.new(phone: "0712 345 678", email_address: "  Agent@Example.COM ")

    assert_equal "0712345678", user.phone
    assert_equal "agent@example.com", user.email_address
  end

  test "needs a name, a valid phone and a password of at least 10 characters" do
    user = User.new(email_address: "new@example.com", phone: "123", password: "short")

    assert_not user.valid?
    assert_includes user.errors.attribute_names, :name
    assert_includes user.errors.attribute_names, :phone
    assert_includes user.errors.attribute_names, :password
  end

  test "an unknown role is invalid instead of crashing" do
    assert_not User.new(role: "janitor").valid?
  end

  test "email addresses are unique" do
    duplicate = User.new(name: "SAMPLE Duplicate", email_address: users(:owner).email_address,
                         phone: "0712345678", password: "a-long-enough-password")

    assert_not duplicate.valid?
    assert_includes duplicate.errors.attribute_names, :email_address
  end
end
