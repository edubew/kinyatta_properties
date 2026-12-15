require "test_helper"
require_relative "../../test_helpers/photo_test_helper"

class Admin::PropertyPhotosTest < ActionDispatch::IntegrationTest
  include PhotoTestHelper

  setup do
    @house = properties(:sample_house) # belongs to the agent
    @land = properties(:sample_land)   # belongs to the owner
    attach_photo(@house, "first.png")
    attach_photo(@house, "second.png")
    attach_photo(@land, "land.png")
  end

  # test "the edit page lists each photo with its buttons" do
  #   sign_in_as users(:agent)

  #   get edit_admin_property_url(@house)

  #   assert_response :success
  #   assert_select "ul.photo-manager li", 2
  # end

  test "an agent can remove a photo from their own listing" do
    sign_in_as users(:agent)
    photo = @house.photos_attachments.first

    assert_difference({ "ActiveStorage::Attachment.count" => -1, "ActiveStorage::Blob.count" => -1 }) do
      delete admin_property_photo_url(@house, photo)
    end

    assert_redirected_to edit_admin_property_url(@house)
    assert_equal 1, @house.photos_attachments.reload.count
  end

  test "an agent cannot remove a photo from someone else's listing" do
    sign_in_as users(:agent)

    assert_no_difference "ActiveStorage::Attachment.count" do
      delete admin_property_photo_url(@land, @land.photos_attachments.first)
    end

    assert_response :not_found
  end

  test "a photo id from another listing does not work under your own listing's URL" do
    sign_in_as users(:agent)

    assert_no_difference "ActiveStorage::Attachment.count" do
      delete admin_property_photo_url(@house, @land.photos_attachments.first)
    end

    assert_response :not_found
  end

  test "an agent can choose the cover photo of their own listing" do
    sign_in_as users(:agent)
    second = @house.photos_attachments.order(:id).last

    patch cover_admin_property_photo_url(@house, second)

    assert_redirected_to edit_admin_property_url(@house)
    assert_equal second.id, @house.reload.cover_photo_id
  end

  test "an agent cannot choose the cover photo of someone else's listing" do
    sign_in_as users(:agent)

    patch cover_admin_property_photo_url(@land, @land.photos_attachments.first)

    assert_response :not_found
    assert_nil @land.reload.cover_photo_id
  end

  test "removing the cover photo clears the cover and the first photo takes over" do
    sign_in_as users(:agent)
    first, second = @house.photos_attachments.order(:id).to_a
    @house.update_column(:cover_photo_id, second.id)

    delete admin_property_photo_url(@house, second)

    assert_nil @house.reload.cover_photo_id
    assert_equal first, @house.cover_photo
  end
end
