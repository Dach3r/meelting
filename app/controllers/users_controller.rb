class UsersController < ApplicationController
  include ProfileScoped

  POPULAR_LIMIT = 6

  def show
    @popular_repositories = @profile_repositories.includes(:license).recently_pushed.limit(POPULAR_LIMIT)
    @contributions = Contributions::Calendar.call(@profile, public_only: !profile_owner?) unless private_profile_for_visitor?
  end

  private

  def profile_tab
    :overview
  end
end
