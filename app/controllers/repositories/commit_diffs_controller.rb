module Repositories
  class CommitDiffsController < ApplicationController
    include RepositoryScoped

    EXPANDED_CONTEXT = 20

    def show
      @repository = find_repository
      @ref = requested_ref(@repository)
      @sha = @repository.commit_for(@ref) or raise ActiveRecord::RecordNotFound
      @git = @repository.git
      @commit = @git.last_commit(@sha)
      @diff = @git.commit_diff(@sha)
      load_merge_revert if @commit.merge?
      back_url = params[:back_url]
      @back_url = back_url if back_url.is_a?(String) && %r{\A/(?!/)[^\\\x00-\x20\x7f]*\z}.match?(back_url)
      load_file_action if params[:mode].present?
    end

    private

    def load_merge_revert
      id = @git.pull_request_id_for_merge(@sha)
      if id
        @merged_pull_request = @repository.pull_requests.find_by(id: id)
        return unless @merged_pull_request

        @revert_commit = @git.pull_request_revert_commit(id)
        @revert_available = !@revert_commit && repository_owner? && RevertMerge.available?(@repository,
          merge: @sha, branch: @merged_pull_request.target_branch, user: Current.user, pull_request: @merged_pull_request)
      else
        @revert_commit = @git.revert_commit(@git.commit_revert_ref(@sha))
        return if @revert_commit || !repository_owner?

        @revert_branches = @git.branches_containing(@sha).select do |branch|
          RevertMerge.available?(@repository, merge: @sha, branch: branch, user: Current.user)
        end
        @revert_branch = @repository.default_branch.presence_in(@revert_branches) || @revert_branches.first
      end
    end

    def load_file_action
      index = params[:file].to_s
      raise ActiveRecord::RecordNotFound unless /\A\d{1,8}\z/.match?(index)

      @selected_index = index.to_i
      file = @diff.files[@selected_index] or raise ActiveRecord::RecordNotFound
      @mode = params[:mode]
      case @mode
      when "view"
        revision = @git.object_type(@sha, file.path) == "blob" ? @sha : @git.commit_parent(@sha)
        raise ActiveRecord::RecordNotFound unless revision && @git.object_type(revision, file.path) == "blob"

        redirect_to helpers.repository_file_path(@repository, file.path, ref: "#{Repository::Git::SNAPSHOT_PREFIX}#{revision}")
      when "preview"
        @preview = render_markdown(file)
      when "context"
        @expanded = @git.commit_diff(@sha, paths: [file.path, file.previous_path].compact, context: EXPANDED_CONTEXT)
      when "ask"
        @question_patch = file.lines.map(&:text).join("\n")
      else
        raise ActiveRecord::RecordNotFound
      end
    end

    def render_markdown(file)
      bytes = @git.blob_at(@sha, file.path, max_bytes: Repository::Blob::MAX_TEXT_BYTES) or return
      blob = Repository::Blob.new(path: file.path, bytes: bytes)
      return unless blob.kind == :markdown

      Repositories::RenderMarkdown.call(blob.text, repository: @repository, ref: @ref, path: file.path)
    end
  end
end
