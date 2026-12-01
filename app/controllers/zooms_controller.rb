class ZoomsController < ApplicationController
  def update
    Current.user.update!(zoom: params.expect(:zoom))
    redirect_back_or_to settings_path, status: :see_other
  end
end
