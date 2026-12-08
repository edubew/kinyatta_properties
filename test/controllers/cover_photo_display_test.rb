require "test_helper"
require_relative "../test_helpers/photo_test_helper"

class CoverPhotoDisplayTest < ActionDispatch::IntegrationTest
  include PhotoTestHelper

  setup do
    @house = properties(:sample_house) # belongs to the agent
    attach_photo(@house, "first.png")
    attach_photo(@house, "second.png")
    @second = @house.photos_attachments.find { |attachment| attachment.filename.to_s == "second.png" }
    @house.update_column(:cover_photo_id, @second.id)
  end

  test "the public catalogue shows the chosen cover photo" do
    @house.update_column(:status, "published")

    get properties_url

    assert_response :success
    assert_includes photo_names, "second.png"
    assert_not_includes photo_names, "first.png"
  end

  test "the public listing page puts the cover photo first" do
    @house.update_column(:status, "published")

    get property_url(@house)

    assert_response :success
    assert_equal %w[second.png first.png], photo_names
  end

  test "the admin listing table shows the chosen cover photo" do
    sign_in_as users(:agent)

    get admin_properties_url

    assert_response :success
    assert_includes photo_names, "second.png"
    assert_not_includes photo_names, "first.png"
  end

  test "the admin listing page puts the cover photo first" do
    sign_in_as users(:agent)

    get admin_property_url(@house)

    assert_response :success
    assert_equal %w[second.png first.png], photo_names
  end

  test "saving the edit form does not reset the chosen cover" do
    sign_in_as users(:agent)
    kept = @house.photos.map(&:signed_id)

    patch admin_property_url(@house), params: { property: { title: "SAMPLE renamed", photos: kept } }

    assert_response :redirect
    assert_equal "SAMPLE renamed", @house.reload.title
    assert_equal @second.id, @house.cover_photo_id
    assert_equal 2, @house.photos_attachments.count
  end

  private

  # The two test photos, in the order the page shows them, taken from the image URLs.
  def photo_names
    css_select("img").filter_map { |img| img["src"].to_s[%r{[^/]+\.png}] }.select { |name| %w[first.png second.png].include?(name) }
  end
end
