class Admin::PropertyPhotosController < Admin::BaseController
  before_action :set_property
  before_action :set_photo

  def destroy
    @photo.purge
    redirect_to edit_admin_property_path(@property), notice: "Photo removed.", status: :see_other
  end

  def cover
    # update_column on purpose: picking a cover should not fail because of an unrelated validation.
    @property.update_column(:cover_photo_id, @photo.id)
    redirect_to edit_admin_property_path(@property), notice: "Cover photo updated."
  end

  private

  def set_property
    @property = Property.visible_to(Current.user).find(params.expect(:property_id))
  end

  def set_photo
    @photo = @property.photos_attachments.find(params.expect(:id))
  end
end
