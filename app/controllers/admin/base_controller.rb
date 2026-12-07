class Admin::BaseController < ApplicationController
  layout "admin"

  private

  def require_owner
    head :not_found unless Current.user.owner?
  end
end
