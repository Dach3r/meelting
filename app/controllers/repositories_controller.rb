class RepositoriesController < ApplicationController
  rate_limit to: 5, within: 5.minutes, only: :destroy, by: -> { Current.user.id },
    with: -> { redirect_to user_repositories_path(Current.user.username), alert: t("repositories.destroy.rate_limited"), status: :see_other }

  def new
    @repository = Current.user.repositories.new
    @taken_slugs = Current.user.repositories.pluck(:slug)
    @licenses = License.selectable
  end

  def create
    @repository = Current.user.repositories.new(repository_params)

    if Repositories::Create.call(@repository)
      redirect_to repository_path(Current.user.username, @repository.slug), notice: t(".created")
    else
      @taken_slugs = Current.user.repositories.pluck(:slug)
      @licenses = License.selectable
      render :new, status: :unprocessable_entity
    end
  end

  def destroy
    raise ActiveRecord::RecordNotFound unless params[:username] == Current.user.username

    repository = Current.user.repositories.active.find_by!(slug: params[:repository_slug])
    unless valid_deletion_password?
      return redirect_to repository_path(Current.user.username, repository.slug), alert: t(".invalid_password"), status: :see_other
    end

    if repository.destroy_if_empty
      redirect_to user_repositories_path(Current.user.username), notice: t(".deleted"), status: :see_other
    else
      redirect_to repository_path(Current.user.username, repository.slug), alert: t(".initialized"), status: :see_other
    end
  end

  private

  def valid_deletion_password?
    password = params[:password]
    password.is_a?(String) && password.bytesize.between?(1, ActiveModel::SecurePassword::MAX_PASSWORD_LENGTH_ALLOWED) &&
      Current.user.authenticate(password)
  end

  def repository_params
    params.expect(repository: %i[name description visibility license_id])
  end
end
