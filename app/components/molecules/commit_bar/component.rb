module Molecules
  module CommitBar
    # Last commit of a folder or file: author, subject, SHA, age and a link to the history.
    class Component < ViewComponent::Base
      VARIANTS = {
        table: { box: "gap-3 bg-raised px-5 py-3", icon: :git_commit_horizontal },
        card: { box: "gap-2.5 rounded-[14px] border border-line bg-raised px-4 py-[11px] text-[13.5px]", icon: :history }
      }.freeze

      def initialize(commit:, author:, count:, history_path:, diff_path:, variant: :table)
        @commit = commit
        @author = author
        @count = count
        @history_path = history_path
        @diff_path = diff_path
        @variant = VARIANTS.fetch(variant)
      end

      private

      attr_reader :commit, :author, :count, :history_path, :diff_path, :variant

      def ago
        t("repositories.code.ago", time: time_ago_in_words(commit.authored_at + 30.seconds))
      end
    end
  end
end
