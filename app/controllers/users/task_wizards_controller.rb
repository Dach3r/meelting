module Users
  class TaskWizardsController < TasksController
    include Wicked::Wizard

    steps(*Task::WIZARD_STEPS)

    before_action :require_task_owner
    before_action :load_draft

    rescue_from Wicked::Wizard::InvalidStepError, with: -> { head :not_found }

    def show
      render_step
    end

    def update
      save_step(publish: false)
    end

    def publish
      return head :bad_request unless step == Task::WIZARD_STEPS.last

      save_step(publish: true)
    end

    private

    def save_step(publish:)
      revision = Integer(params[:revision] || params[:draft_revision] || 0, exception: false)
      return head :unprocessable_entity unless revision&.between?(0, 9_007_199_254_740_991)

      values = params.expect(task: Task::WIZARD_FIELDS)
      return head :payload_too_large if values.to_h.to_json.bytesize > 256.kilobytes

      if @task.save_wizard(values, step: step, revision: revision, publish: publish)
        if publish
          redirect_to user_task_path(@owner.username, @task), notice: t("tasks.created"), status: :see_other
        else
          head :no_content
        end
      elsif publish
        render_step(status: :unprocessable_entity)
      else
        head :unprocessable_entity
      end
    end

    def load_draft
      raise ActiveRecord::RecordNotFound unless Task::WIZARD_STEPS.include?(step)

      @task = @owner.tasks.created.find(params[:user_task_id])
      @wizard = true
    end

    def render_step(status: :ok)
      load_form_options
      @draft_step = step.to_s
      @draft_revision = @task.wizard_revision
      render "users/tasks/new", status: status
    end
  end
end
