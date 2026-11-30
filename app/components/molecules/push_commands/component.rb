module Molecules
  module PushCommands
    class Component < ViewComponent::Base
      MODES = %i[new existing].freeze

      def initialize(repository:)
        @repository = repository
      end

      private

      attr_reader :repository

      def username
        repository.user.username
      end

      def transport_urls
        { ssh: helpers.repository_ssh_url(repository), https: helpers.repository_remote_url(repository) }.compact
      end

      def commands(mode, url)
        branch = repository.default_branch
        remote = "git remote add origin #{Shellwords.escape(url)}"
        push = "git push -u origin #{branch}"

        case mode
        when :new
          [
            %(echo "# #{repository.slug}" >> README.md),
            "git init",
            "git add README.md",
            %(git commit -m "#{t("repositories.push.first_commit")}"),
            "git branch -M #{branch}",
            remote,
            push
          ]
        when :existing
          [remote, "git branch -M #{branch}", push]
        end
      end
    end
  end
end
