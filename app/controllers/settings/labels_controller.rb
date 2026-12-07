module Settings
  class LabelsController < ApplicationController
    def create
      repository = Current.user.repositories.active.find(label_params[:repository_id])
      label = repository.labels.new(name: label_params[:name])
      if label.save
        redirect_to settings_section_path("labels"), notice: t("settings.labels.created"), status: :see_other
      else
        redirect_to settings_section_path("labels"), alert: label.errors.full_messages.to_sentence, status: :see_other
      end
    end

    def destroy
      Label.owned_by(Current.user).find(params[:id]).destroy!
      redirect_to settings_section_path("labels"), notice: t("settings.labels.deleted"), status: :see_other
    end

    private

    def label_params
      params.expect(label: %i[repository_id name])
    end
  end
end
