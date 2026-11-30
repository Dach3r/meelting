module Repositories
  class TaskCommentsController < ApplicationController
    include RepositoryScoped

    def create
      repository = find_repository
      raise ActiveRecord::RecordNotFound unless repository.user == Current.user
      task = repository.tasks.find(params[:task_id])
      comment = task.comments.new(comment_params.merge(user: Current.user))
      if comment.save
        redirect_to repository_task_path(repository.user.username, repository.slug, task, anchor: "comments"), notice: t("tasks.comment_added")
      else
        redirect_to repository_task_path(repository.user.username, repository.slug, task), alert: comment.errors.full_messages.to_sentence, status: :see_other
      end
    end

    private

    def comment_params
      params.expect(task_comment: [:body])
    end
  end
end
