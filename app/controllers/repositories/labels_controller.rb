module Repositories
  class LabelsController < ApplicationController
    include RepositoryScoped

    before_action :set_repository
    before_action :require_repository_owner

    def index
      @labels = @repository.labels.order(:name)
      @label = @repository.labels.new
    end

    def create
      @label = @repository.labels.new(label_params)
      if @label.save
        redirect_to repository_labels_path(@repository.user.username, @repository.slug), notice: t("labels.created")
      else
        @labels = @repository.labels.order(:name)
        render :index, status: :unprocessable_entity
      end
    end

    def destroy
      @repository.labels.find(params[:id]).destroy!
      redirect_to repository_labels_path(@repository.user.username, @repository.slug), notice: t("labels.deleted")
    end

    private

    def set_repository
      @repository = find_repository
    end

    def require_repository_owner
      unless authenticated?
        request_authentication
        return
      end
      raise ActiveRecord::RecordNotFound unless @repository.user == Current.user
    end

    def label_params
      params.expect(label: %i[name])
    end
  end
end
