module Molecules
  module CloneMenu
    class Component < ViewComponent::Base
      ARCHIVE_FORMATS = Repository::Git::ARCHIVE_FORMATS

      def initialize(repository:, ref: nil, git_token: nil, owner: false)
        @repository = repository
        @owner = owner
        @ref = ref.presence || repository.default_branch
        @git_token = git_token
      end

      private

      attr_reader :repository, :ref, :git_token, :owner

      def remote_url
        @remote_url ||= helpers.repository_remote_url(repository)
      end

      def ssh_url
        helpers.repository_ssh_url(repository)
      end

      def token_notice
        return unless owner

        if git_token.nil?
          :missing
        elsif git_token.expiring_soon?
          :expiring
        end
      end

      def archive_path(format)
        helpers.repository_download_path(repository, ref: ref, format: format)
      end
    end
  end
end
