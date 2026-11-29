module ProfileScoped
  extend ActiveSupport::Concern

  included do
    allow_unauthenticated_access
    before_action :resume_session, :set_profile
    layout "profile"
    helper_method :profile_owner?, :profile_tab, :private_profile_for_visitor?
  end

  private

  def set_profile
    @profile = User.find_by!(username: params[:username])
    return render "users/private_profile" if private_profile_for_visitor?

    @profile_repositories = @profile.repositories_visible_to(Current.user)
    @profile_counts = @profile_repositories.group(:visibility).count
  end

  def private_profile_for_visitor?
    @profile.profile_visibility_private? && !profile_owner?
  end

  def profile_owner?
    @profile == Current.user
  end
end
