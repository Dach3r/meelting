class ThemesController < ApplicationController
  def update
    Current.user.update!(theme: params.expect(:theme))
    redirect_back_or_to settings_path, status: :see_other
  end
end
