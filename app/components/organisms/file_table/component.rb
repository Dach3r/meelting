module Organisms
  module FileTable
    class Component < ViewComponent::Base
      MEMORY_PATHS = %w[.project AGENTS.md].freeze

      def initialize(repository:, tree:)
        @repository = repository
        @tree = tree
      end

      private

      attr_reader :repository, :tree

      def entry_href(entry)
        entry.tree? ? helpers.repository_code_path(repository, ref: tree.ref, path: entry.path) : helpers.repository_file_path(repository, entry.path, ref: tree.ref)
      end

      def name_classes(entry)
        class_names("min-w-0 truncate", "text-lime-deep dark:text-lime" => MEMORY_PATHS.include?(entry.path))
      end

      def author(commit)
        tree.authors.fetch(commit.author_email, commit.author_name)
      end

      def ago(commit)
        t("repositories.code.ago", time: time_ago_in_words(commit.authored_at + 30.seconds))
      end

      def parent_path
        tree.path.rpartition("/").first
      end
    end
  end
end
