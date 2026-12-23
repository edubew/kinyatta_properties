require "test_helper"

class SiteHelperTest < ActionView::TestCase
  include PropertiesHelper

  test "there is no site phone while PUBLIC_PHONE is blank" do
    with_public_phone(nil) { assert_nil site_phone }
    with_public_phone("   ") { assert_nil site_phone }
  end

  test "an international number keeps its display text and gets a tel link" do
    with_public_phone("+254 712 345 678") do
      assert_equal({ display: "+254 712 345 678", href: "tel:+254712345678" }, site_phone)
    end
  end

  test "a local number is dialled in international format" do
    with_public_phone("0712 345 678") do
      assert_equal "tel:+254712345678", site_phone[:href]
    end
  end

  private

  def with_public_phone(value)
    original = ENV["PUBLIC_PHONE"]
    ENV["PUBLIC_PHONE"] = value
    yield
  ensure
    ENV["PUBLIC_PHONE"] = original
  end
end
