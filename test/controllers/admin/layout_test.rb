require "test_helper"

class Admin::LayoutTest < ActionDispatch::IntegrationTest
  test "admin pages are complete documents with a title and a viewport" do
    sign_in_as users(:owner)

    get admin_root_url

    assert_match(/\A<!DOCTYPE html>/i, response.body)
    assert_select "html[lang=en] head title", text: "Overview"
    assert_select "head meta[name=viewport]"
    assert_select "head link[rel=stylesheet]"
  end
end
