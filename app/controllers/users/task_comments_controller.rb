module Users
  class TaskCommentsController < ApplicationController
    include TaskOwnerScoped

    before_action :require_task_owner

    def create
      task = find_task(params[:task_id] || params[:user_task_id])
      comment = task.comments.new(comment_params.merge(user: Current.user))
      if comment.save
        redirect_to user_task_conversations_path(@owner.username, task, anchor: "comments"), notice: t("tasks.comment_added"), status: :see_other
      else
        redirect_to user_task_conversations_path(@owner.username, task), alert: comment.errors.full_messages.to_sentence, status: :see_other
      end
    end

    def preview
      render html: helpers.render_markdown(params[:body].to_s)
    end

    private

    def comment_params
      params.expect(task_comment: [:body])
    end
  end
end
