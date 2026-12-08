module Users
  class TaskCommentsController < ApplicationController
    include TaskOwnerScoped

    before_action :require_task_owner

    def create
      task = find_task(params[:task_id] || params[:user_task_id])
      comment = task.comments.new(comment_params.merge(user: Current.user))
      if comment.save
        respond_to do |format|
          format.turbo_stream { render turbo_stream: created_streams(task, comment) }
          format.html { redirect_to user_task_conversations_path(@owner.username, task, anchor: "comments"), status: :see_other }
        end
      else
        respond_to do |format|
          format.turbo_stream { render turbo_stream: error_streams(comment.errors.full_messages.to_sentence), status: :unprocessable_entity }
          format.html { redirect_to user_task_conversations_path(@owner.username, task), alert: comment.errors.full_messages.to_sentence, status: :see_other }
        end
      end
    end

    def preview
      render html: helpers.render_markdown(params[:body].to_s)
    end

    private

    def comment_params
      params.expect(task_comment: [:body])
    end

    def created_streams(task, comment)
      [
        turbo_stream.remove("task_comments_empty"),
        turbo_stream.append("task_comments_list", partial: "users/task_comments/comment", locals: { comment: comment }),
        turbo_stream.update("task_comments_count", task.comments.count),
        turbo_stream.replace("task_comment_composer", partial: "users/task_comments/composer", locals: { owner: @owner, task: task })
      ]
    end

    def error_streams(message)
      flash.now[:alert] = message
      [
        turbo_stream.remove("flash_toasts"),
        turbo_stream.append("body", partial: "shared/flash_toasts")
      ]
    end
  end
end
