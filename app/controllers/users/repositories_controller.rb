class Users::RepositoriesController < ApplicationController
  include ProfileScoped

  def index
    @query = params[:q].to_s.strip
    @repositories = @profile_repositories.includes(:license).recently_pushed
    @repositories = @repositories.matching(@query) if @query.present?
  end

  private

  def profile_tab
    :repositories
  end
end
