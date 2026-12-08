require "base64"

module PhotoTestHelper
  # A real 1x1 PNG, so Active Storage treats it as an image.
  PIXEL = Base64.decode64("iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==")

  def attach_photo(property, filename = "pixel.png")
    blob = ActiveStorage::Blob.create_and_upload!(io: StringIO.new(PIXEL), filename: filename, content_type: "image/png")
    ActiveStorage::Attachment.create!(name: "photos", record: property, blob: blob)
  end
end
