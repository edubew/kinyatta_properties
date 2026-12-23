require "test_helper"

class SiteChromeTest < ActionDispatch::IntegrationTest
  test "the header and footer carry the client's logo" do
    get root_url

    assert_select "header .public-site-header__brand img[src*='leuk-logo-compact']"
    assert_select "footer .public-site-footer__brand img[src*='leuk-logo']"
  end

  test "the header offers a call button when PUBLIC_PHONE is set" do
    with_public_phone("+254 712 345 678") { get root_url }

    assert_select "header a.public-site-header__call[href=?]", "tel:+254712345678"
    assert_select "header a.public-site-header__call[aria-label*='+254 712 345 678']"
    assert_select "footer a[href=?]", "tel:+254712345678"
  end

  test "the header falls back to an Enquire button while there is no number" do
    with_public_phone(nil) { get root_url }

    assert_select "header a.public-site-header__call", count: 0
    assert_select "header .public-site-header__actions a[href=?]", contact_path, text: "Enquire"
  end

  test "owners can still list a property from the header" do
    get root_url

    assert_select "header .public-site-header__actions a[href=?]", new_listing_request_path, text: "List your property"
  end

  test "the page declares the new favicon and app icon" do
    get root_url

    assert_select "link[rel=icon][href='/favicon.ico']"
    assert_select "link[rel=icon][href='/icon.svg']"
    assert_select "link[rel=apple-touch-icon][href='/apple-touch-icon.png']"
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
