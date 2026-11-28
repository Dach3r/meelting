module Molecules
  module CloneMenu
    class Component < ViewComponent::Base
      EDITORS = %i[vscode cursor].freeze
      ARCHIVE_FORMATS = Repository::Git::ARCHIVE_FORMATS

      def initialize(repository:, ref: nil, size: nil, branches_count: nil, git_token: nil)
        @repository = repository
        @ref = ref.presence || repository.default_branch
        @size = size
        @branches_count = branches_count
        @git_token = git_token
      end

      private

      attr_reader :repository, :ref, :size, :branches_count, :git_token

      def remote_url
        @remote_url ||= helpers.repository_remote_url(repository)
      end

      def stats
        [
          (size && [helpers.number_to_human_size(size), t("repositories.clone_menu.stats.size")]),
          (branches_count && [branches_count, t("repositories.clone_menu.stats.branches", count: branches_count)]),
          [repository.default_branch, t("repositories.clone_menu.stats.default_branch")]
        ].compact
      end

      def token_notice
        if git_token.nil?
          :missing
        elsif git_token.expiring_soon?
          :expiring
        end
      end

      def editor_url(editor)
        "#{editor}://vscode.git/clone?url=#{ERB::Util.url_encode(remote_url)}"
      end

      def archive_path(format)
        helpers.repository_archive_path(repository.user.username, repository.slug, "#{ref}.#{format}")
      end
    end
  end
end
