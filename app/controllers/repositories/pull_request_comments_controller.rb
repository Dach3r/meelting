module Repositories
  class PullRequestCommentsController < ApplicationController
    include RepositoryScoped

    def create
      @repository = find_repository
      raise ActiveRecord::RecordNotFound unless repository_owner?

      pull_request = @repository.pull_requests.find(params[:pull_request_id])
      comment = pull_request.comments.new(params.expect(pull_request_comment: [:body]).merge(user: Current.user))
      path = repository_pull_request_path(@repository.user.username, @repository.slug, pull_request, status: params[:status].presence_in(PullRequestsController::FILTERS), q: params[:q].presence, anchor: "comments")
      if comment.save
        redirect_to path, notice: t("pull_requests.comment_added"), status: :see_other
      else
        redirect_to path, alert: comment.errors.full_messages.to_sentence, status: :see_other
      end
    end
  end
end
