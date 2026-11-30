class RepositoriesController < ApplicationController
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
    if repository.destroy_if_empty
      redirect_to user_repositories_path(Current.user.username), notice: t(".deleted"), status: :see_other
    else
      redirect_to repository_path(Current.user.username, repository.slug), alert: t(".initialized"), status: :see_other
    end
  end

  private

  def repository_params
    params.expect(repository: %i[name description visibility license_id])
  end
end
