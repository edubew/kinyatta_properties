require "test_helper"
require_relative "../test_helpers/photo_test_helper"

class PropertyCoverPhotoTest < ActiveSupport::TestCase
  include PhotoTestHelper

  test "the cover photo is the chosen one, otherwise the first" do
    property = properties(:sample_house)
    attach_photo(property, "a.png")
    attach_photo(property, "b.png")
    first, second = property.photos_attachments.reload.order(:id).to_a

    assert_equal first, property.cover_photo

    property.update_column(:cover_photo_id, second.id)
    property.reload

    assert_equal second, property.cover_photo
    assert_equal [ second, first ], property.photos_cover_first
  end

  test "a listing without photos has no cover photo" do
    property = properties(:sample_house)

    assert_nil property.cover_photo
    assert_empty property.photos_cover_first
  end
end
