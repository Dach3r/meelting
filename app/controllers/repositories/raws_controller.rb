module Repositories
  # Serves a file's bytes for <img>/<video>/<iframe> embeds, Raw and Download. Repository
  # content is untrusted, so anything opened directly runs sandboxed (PDF viewers refuse a sandbox).
  class RawsController < ApplicationController
    include RepositoryScoped

    SANDBOX = "default-src 'none'; img-src 'self' data:; media-src 'self'; style-src 'unsafe-inline'; sandbox".freeze

    def show
      blob = find_blob(find_repository)

      response.headers["Content-Security-Policy"] = SANDBOX unless blob.kind == :pdf
      response.headers["Accept-Ranges"] = "bytes"
      options = { filename: blob.name, type: content_type(blob), disposition: download?(blob) ? "attachment" : "inline" }

      if (range = requested_range(blob))
        response.headers["Content-Range"] = "bytes #{range.begin}-#{range.end}/#{blob.size}"
        send_data blob.bytes.byteslice(range), status: :partial_content, **options
      else
        send_data blob.bytes, **options
      end
    end

    private

    # Safari only plays media that it can fetch in byte ranges. Multi-range requests get the whole file.
    def requested_range(blob)
      ranges = Rack::Utils.get_byte_ranges(request.get_header("HTTP_RANGE"), blob.size)
      ranges.first if ranges&.one?
    end

    def content_type(blob)
      return blob.mime_type if blob.media?

      blob.kind == :binary ? "application/octet-stream" : "text/plain; charset=utf-8"
    end

    def download?(blob)
      params[:download].present? || blob.kind == :binary
    end
  end
end
