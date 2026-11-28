module Repositories
  # Serves a file's bytes for <img>/<video>/<iframe> embeds, Raw and Download. Repository
  # content is untrusted, so anything opened directly runs sandboxed (PDF viewers refuse a sandbox).
  class RawsController < ApplicationController
    include RepositoryScoped

    SANDBOX = "default-src 'none'; img-src 'self' data:; media-src 'self'; style-src 'unsafe-inline'; sandbox".freeze

    def show
      blob = find_blob(find_repository)

      response.headers["Content-Security-Policy"] = SANDBOX unless blob.kind == :pdf
      send_data blob.bytes, filename: blob.name, type: content_type(blob), disposition: download?(blob) ? "attachment" : "inline"
    end

    private

    def content_type(blob)
      return blob.mime_type if blob.media?

      blob.kind == :binary ? "application/octet-stream" : "text/plain; charset=utf-8"
    end

    def download?(blob)
      params[:download].present? || blob.kind == :binary
    end
  end
end
