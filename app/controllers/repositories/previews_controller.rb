module Repositories
  # First lines of a file and its last commit, for the file finder preview.
  class PreviewsController < ApplicationController
    include RepositoryScoped

    LINES = 14
    LINE_WIDTH = 160

    def show
      repository = find_repository
      blob = find_blob(repository)
      commit = repository.git.last_commit(repository.commit_for(requested_ref(repository)), blob.path)

      render json: { lines: preview_lines(blob), commit: commit_payload(commit) }
    end

    private

    def preview_lines(blob)
      return [] unless blob.text?

      blob.lines.first(LINES).map { |line_| line_.first(LINE_WIDTH) }
    end

    def commit_payload(commit)
      return unless commit

      gitmoji, type, description = commit.subject_parts
      { gitmoji: gitmoji, type: type, description: description }
    end
  end
end
