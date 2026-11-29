class Users::StarsController < ApplicationController
  include ProfileScoped

  def index
    redirect_to user_path(@profile.username) if private_profile_for_visitor?
  end

  private

  def profile_tab
    :stars
  end
end
