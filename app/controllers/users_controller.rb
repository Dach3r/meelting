class UsersController < ApplicationController
  include ProfileScoped

  POPULAR_LIMIT = 6

  def show
    @popular_repositories = @profile_repositories.includes(:license).recently_pushed.limit(POPULAR_LIMIT)
    @contributions = Contributions::Calendar.call(@profile, public_only: !profile_owner?) unless private_profile_for_visitor?
    @selected_date = selected_date
  end

  private

  def selected_date
    Date.iso8601(params[:date]) if params[:date].present?
  rescue Date::Error
    nil
  end

  def profile_tab
    :overview
  end
end
