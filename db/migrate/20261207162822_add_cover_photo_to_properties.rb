class AddCoverPhotoToProperties < ActiveRecord::Migration[8.1]
  def change
    add_column :properties, :cover_photo_id, :bigint
    add_foreign_key :properties, :active_storage_attachments, column: :cover_photo_id, on_delete: :nullify
  end
end
