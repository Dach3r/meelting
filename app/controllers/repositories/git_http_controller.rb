module Repositories
  # Smart HTTP endpoint for git clients. Authenticates with an access token over HTTP Basic (the
  # username is ignored), not with the browser session. Public repositories can be read without
  # a token; private ones and every push need a token owned by the repository's owner.
  class GitHttpController < ApplicationController
    REALM = "Meelting".freeze

    allow_unauthenticated_access
    skip_forgery_protection
    rate_limit to: 120, within: 1.minute, with: -> { head :too_many_requests }

    before_action :set_service
    before_action :authorize_repository

    def info_refs
      serve "/info/refs"
    end

    def upload_pack
      serve "/git-upload-pack"
    end

    def receive_pack
      serve "/git-receive-pack"
    end

    private

    def set_service
      @service = action_name == "info_refs" ? params[:service].to_s : "git-#{action_name.dasherize}"
      head :forbidden unless Repository::HttpBackend::SERVICES.include?(@service)
    end

    def authorize_repository
      if request.authorization.present?
        @access_token = authenticate_with_http_basic { |_username, password_| AccessToken.authenticate(password_, scope: required_scope) }
        return request_http_basic_authentication(REALM) unless @access_token
      end

      @repository = owned_repository || public_repository
      return if @repository

      @access_token ? head(:not_found) : request_http_basic_authentication(REALM)
    end

    def owned_repository
      user = @access_token&.user
      user.repositories.active.find_by(slug: params[:repository_slug]) if user&.username == params[:username]
    end

    def public_repository
      return if push?

      User.find_by(username: params[:username])&.repositories&.active&.visibility_public&.find_by(slug: params[:repository_slug])
    end

    def push?
      @service == "git-receive-pack"
    end

    def required_scope
      push? ? :git_write : :git_read
    end

    def serve(path)
      repository = @repository
      backend = Repository::HttpBackend.new(repository).call(path, request: request, remote_user: @access_token&.user&.username) do
        repository.record_push if push? && request.post? && repository.git_path.directory?
      end

      response.headers.merge!(backend.headers)
      self.status = backend.status
      self.response_body = backend.body
    end
  end
end
