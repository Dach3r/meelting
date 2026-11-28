class UsersController < ApplicationController
  include ProfileScoped

  POPULAR_LIMIT = 6

  def show
    @popular_repositories = @profile_repositories.includes(:license).recently_pushed.limit(POPULAR_LIMIT)
  end

  private

  def profile_tab
    :overview
  end
end
