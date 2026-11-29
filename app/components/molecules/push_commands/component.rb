module Molecules
  module PushCommands
    class Component < ViewComponent::Base
      MODES = %i[new existing].freeze

      def initialize(repository:, access_token: nil)
        @repository = repository
        @access_token = access_token
      end

      private

      attr_reader :repository, :access_token

      def username
        repository.user.username
      end

      def remote_url
        URI.join(root_url, "#{username}/#{repository.slug}.git").to_s
      end

      def commands(mode)
        branch = repository.default_branch
        remote = "git remote add origin #{remote_url}"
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
