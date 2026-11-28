class Users::StarsController < ApplicationController
  include ProfileScoped

  def index
  end

  private

  def profile_tab
    :stars
  end
end
