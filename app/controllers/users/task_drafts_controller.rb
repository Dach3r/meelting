module Users
  class TaskDraftsController < ApplicationController
    include TaskOwnerScoped
    include Wicked::Wizard

    steps(*TaskDraft::STEPS)

    prepend_before_action :require_authentication
    before_action :require_task_owner

    rescue_from Wicked::Wizard::InvalidStepError, with: -> { head :not_found }

    def update
      return head :not_found unless TaskDraft::STEPS.include?(step)

      revision = params[:revision].to_s.to_i
      return head :unprocessable_entity unless revision.between?(1, 9_007_199_254_740_991)

      values = params.expect(task: TaskDraft.fields).to_h
      return head :payload_too_large if values.to_json.bytesize > 256.kilobytes

      draft = TaskDraft.create_or_find_by!(user: Current.user)
      draft.store(revision: revision, step: step, next_step: (next_step if TaskDraft::STEPS.include?(next_step)), values: values)
      head :no_content
    end
  end
end
