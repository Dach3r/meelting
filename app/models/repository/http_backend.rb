require "open3"

class Repository
  # Serves one Smart HTTP request by running `git http-backend` as a CGI process. The response
  # body streams the process output and reaps the process once it has been read. The process
  # gets only PATH from the app environment, so no host secrets reach git.
  class HttpBackend
    SERVICES = %w[git-upload-pack git-receive-pack].freeze
    CHUNK_SIZE = 64.kilobytes

    Response = Data.define(:status, :headers, :body)

    def initialize(repository)
      @repository = repository
    end

    def call(path, request:, remote_user: nil, &on_success)
      lock = repository.git.acquire_lock if path == "/git-receive-pack" && repository.git_path.dirname.directory?
      stdin, stdout, process = Open3.popen2(cgi_env(path, request, remote_user), "git", "http-backend", unsetenv_others: true)
      [stdin, stdout].each(&:binmode)
      writer = Thread.new { copy_input(request.body, stdin) }
      body = Body.new(stdout, writer, process, lock, on_success)
      status, headers = read_headers(stdout)
      Response.new(status: status, headers: headers, body: body)
    rescue StandardError
      body ? body.close : lock&.close
      raise
    end

    private

    attr_reader :repository

    def cgi_env(path, request, remote_user)
      {
        "PATH" => ENV["PATH"],
        "GIT_CONFIG_COUNT" => "1",
        "GIT_CONFIG_KEY_0" => "transfer.hideRefs",
        "GIT_CONFIG_VALUE_0" => Repository::Git::PULL_REQUEST_REFS,
        "GIT_PROJECT_ROOT" => repository.git_path.dirname.to_s,
        "GIT_HTTP_EXPORT_ALL" => "1",
        "PATH_INFO" => "/#{repository.git_path.basename}#{path}",
        "REQUEST_METHOD" => request.request_method,
        "QUERY_STRING" => request.query_string,
        "CONTENT_TYPE" => request.get_header("CONTENT_TYPE"),
        "CONTENT_LENGTH" => request.content_length&.to_s,
        "HTTP_CONTENT_ENCODING" => request.get_header("HTTP_CONTENT_ENCODING"),
        "GIT_PROTOCOL" => request.get_header("HTTP_GIT_PROTOCOL"),
        "REMOTE_ADDR" => request.remote_ip,
        "REMOTE_USER" => remote_user
      }.compact
    end

    def copy_input(input, stdin)
      return unless input

      input.rewind if input.respond_to?(:rewind)
      IO.copy_stream(input, stdin)
    rescue Errno::EPIPE, IOError
      nil
    ensure
      stdin.close unless stdin.closed?
    end

    def read_headers(stdout)
      headers = {}
      while (line = stdout.gets&.chomp).present?
        name, value = line.split(":", 2)
        headers[name.strip.downcase] = value.to_s.strip
      end
      status = headers.delete("status").to_i.nonzero? || 200
      [status, headers]
    end

    class Body
      def initialize(stdout, writer, process, lock, on_success)
        @stdout = stdout
        @writer = writer
        @process = process
        @lock = lock
        @on_success = on_success
      end

      def each
        loop { yield @stdout.readpartial(CHUNK_SIZE) }
      rescue EOFError
        @complete = true
      ensure
        close
      end

      def close
        return if @finished

        @finished = true
        @stdout.close unless @stdout.closed?
        @writer.join
        @on_success&.call if @process.value.success? && @complete
      ensure
        @lock&.close unless @lock&.closed?
      end
    end
  end
end
