module Repositories
  class FileEditsController < ApplicationController
    include RepositoryScoped

    before_action { request.format = :html }
    before_action :require_authentication
    before_action :set_writable_repository
    before_action :load_branch

    def new
      directory = params[:directory].to_s
      render_form(:new, path: directory.present? ? "#{directory}/" : "", content: "", base_commit: @head)
    end

    def create
      save(original_path: nil)
    end

    def edit
      blob = find_blob(@repository)
      raise ActiveRecord::RecordNotFound unless blob.text?

      render_form(:edit, path: blob.path, content: blob.text, original_path: blob.path, base_commit: @head)
    end

    def update
      find_blob(@repository)
      save(original_path: params[:path])
    end

    def preview
      html = Repositories::RenderMarkdown.call(params[:content].to_s, repository: @repository, ref: @branch, path: params[:path].to_s)
      render html: html, layout: false
    end

    def highlight
      lines = helpers.highlight_file_source(path: params[:path].to_s, source: params[:content].to_s)
      render partial: "repositories/file_edits/highlight", locals: { lines: lines }, layout: false
    end

    private

    def set_writable_repository
      @repository = find_repository
      raise ActiveRecord::RecordNotFound unless @repository.writable_by?(Current.user) && @repository.initialized?
    end

    def load_branch
      @branch = requested_ref(@repository)
      raise ActiveRecord::RecordNotFound unless @repository.git.branch?(@branch)

      @head = @repository.git.branch_commit(@branch)
    end

    def save(original_path:)
      attributes = params.expect(file_edit: %i[directory name content summary description commit_to new_branch base_commit])
      new_branch = attributes[:new_branch] if attributes[:commit_to] == "new_branch"
      path = "#{attributes[:directory]}#{attributes[:name].to_s.strip}"
      result = Repositories::SaveFile.call(@repository, user: Current.user, branch: @branch, path: path,
        content: attributes[:content], base_commit: attributes[:base_commit], original_path: original_path,
        summary: attributes[:summary], description: attributes[:description], new_branch: new_branch)

      return redirect_after_save(result) if result.status == :saved

      rerender_after_failure(result, attributes, path, original_path)
    end

    def redirect_after_save(result)
      owner = @repository.user.username
      notice = { notice: t("file_edits.saved") }
      if result.branch == @branch
        redirect_to helpers.repository_file_path(@repository, result.path, ref: @branch), status: :see_other, flash: notice
      else
        redirect_to new_repository_pull_request_path(owner, @repository.slug, diff: "#{result.branch}...#{@branch}"), status: :see_other, flash: notice
      end
    end

    def rerender_after_failure(result, attributes, path, original_path)
      base_commit = attributes[:base_commit]
      conflict_diff = nil
      if result.status == :conflict
        # Show what changed upstream; the next save is checked against the current head.
        conflict_diff = @repository.git.diff_between(base_commit, @head, paths: [original_path]) if base_commit.to_s.match?(Repositories::SaveFile::SHA_FORMAT)
        base_commit = @head
      end

      render_form(original_path ? :edit : :new, status: :unprocessable_entity, path: path, content: attributes[:content].to_s,
        base_commit: base_commit, original_path: original_path, error: result.status, conflict_diff: conflict_diff,
        summary: attributes[:summary], description: attributes[:description], commit_to: attributes[:commit_to], new_branch: attributes[:new_branch])
    end

    def render_form(action, status: :ok, **form)
      @form = form
      load_browser(path: form[:original_path])
      render action, status: status
    end
  end
end
