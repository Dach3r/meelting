module ProfileScoped
  extend ActiveSupport::Concern

  included do
    allow_unauthenticated_access
    before_action :resume_session, :set_profile
    layout "profile"
    helper_method :profile_owner?, :profile_tab
  end

  private

  def set_profile
    @profile = User.find_by!(username: params[:username])
    return head :not_found if @profile.profile_visibility_private? && !profile_owner?

    @profile_repositories = @profile.repositories_visible_to(Current.user)
    @profile_counts = @profile_repositories.group(:visibility).count
  end

  def profile_owner?
    @profile == Current.user
  end
end
