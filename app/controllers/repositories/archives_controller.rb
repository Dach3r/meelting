module Repositories
  # Streams a branch snapshot as a zip or tar.gz built by `git archive`, without keeping the whole
  # file in memory. The ETag names the commit, so Rack does not buffer the body to compute one.
  class ArchivesController < ApplicationController
    include RepositoryScoped

    CONTENT_TYPES = { "zip" => "application/zip", "tar.gz" => "application/gzip" }.freeze

    rate_limit to: 20, within: 1.minute, with: -> { head :too_many_requests }

    def show
      @repository = find_repository
      ref, format = if request.path_parameters[:commit_id]
        [requested_ref(@repository), params[:archive_format]]
      else
        split_ref(params[:ref])
      end
      sha = CONTENT_TYPES.key?(format) && @repository.commit_for(ref)
      raise ActiveRecord::RecordNotFound unless sha

      name = "#{@repository.slug}-#{ref.delete_prefix(Repository::Git::SNAPSHOT_PREFIX).tr("/", "-")}"
      response.headers["Content-Type"] = CONTENT_TYPES.fetch(format)
      response.headers["Content-Disposition"] = ActionDispatch::Http::ContentDisposition.format(disposition: "attachment", filename: "#{name}.#{format}")
      response.headers["ETag"] = %("#{sha}.#{format}")
      git = @repository.git
      self.response_body = Enumerator.new { |out_| git.archive(sha, format: format, prefix: "#{name}/") { |chunk_| out_ << chunk_ } }
    end

    private

    def split_ref(value)
      format = CONTENT_TYPES.keys.find { |format_| value.end_with?(".#{format_}") }
      [value.delete_suffix(".#{format}"), format] if format
    end
  end
end
