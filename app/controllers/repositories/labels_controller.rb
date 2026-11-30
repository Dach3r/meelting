module Repositories
  class LabelsController < ApplicationController
    include RepositoryScoped

    layout "settings"

    before_action :set_repository
    before_action :require_repository_owner

    def index
      flash.keep if turbo_frame_request_id == "label_modal"
      @labels = @repository.labels.order(:name)
    end

    def new
      @label = @repository.labels.new
    end

    def create
      @label = @repository.labels.new(label_params)
      if @label.save
        redirect_to repository_labels_path(@repository.user.username, @repository.slug), notice: t("labels.created"), status: :see_other
      else
        render :new, formats: [:html], status: :unprocessable_entity
      end
    end

    def destroy
      @repository.labels.find(params[:id]).destroy!
      redirect_to repository_labels_path(@repository.user.username, @repository.slug), notice: t("labels.deleted"), status: :see_other
    end

    private

    def set_repository
      @repository = find_repository
      @section = "labels"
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
