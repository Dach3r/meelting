module Settings
  class LabelsController < ApplicationController
    def create
      repositories = selected_repositories
      return redirect_to settings_section_path("labels"), alert: t("settings.labels.repositories_required"), status: :see_other if repositories.nil?

      label = Current.user.labels.new(name: label_params[:name], repositories: repositories)
      if label.save
        redirect_to settings_section_path("labels"), notice: t("settings.labels.created"), status: :see_other
      else
        redirect_to settings_section_path("labels"), alert: label.errors.full_messages.to_sentence, status: :see_other
      end
    end

    def update
      label = Current.user.labels.find(params[:id])
      repositories = selected_repositories
      if repositories.nil?
        redirect_to settings_section_path("labels"), alert: t("settings.labels.repositories_required"), status: :see_other
      else
        label.update!(repositories: repositories)
        render turbo_stream: turbo_stream.replace(ActionView::RecordIdentifier.dom_id(label), partial: "settings/label", locals: { label: label.reload, repositories: Current.user.repositories.active.order(:name), open: true })
      end
    end

    def destroy
      Current.user.labels.find(params[:id]).destroy!
      redirect_to settings_section_path("labels"), notice: t("settings.labels.deleted"), status: :see_other
    end

    private

    def label_params
      params.expect(label: %i[name])
    end

    def selected_repositories
      ids = Array(params.dig(:label, :repository_ids)).compact_blank.uniq
      repositories = Current.user.repositories.active.where(id: ids).to_a
      repositories if ids.any? && repositories.size == ids.size
    end
  end
end
