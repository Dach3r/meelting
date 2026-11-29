module Molecules
  module BranchMenu
    class Component < ViewComponent::Base
      def initialize(repository:, current:, refs:, owner: false, destinations: {})
        @destinations = destinations
        @repository = repository
        @current = current
        @refs = refs.reject(&:tag?)
        @owner = owner && !snapshot?
      end

      private

      attr_reader :repository, :current, :refs, :owner

      def snapshot?
        Repository::Git::SNAPSHOT_REF.match?(current.to_s)
      end

      def current_label
        return current unless snapshot?

        t("repositories.branch_menu.snapshot", sha: current.delete_prefix(Repository::Git::SNAPSHOT_PREFIX).first(7))
      end

      def current_ref
        @current_ref ||= refs.find { |ref_| ref_.name == current }
      end

      def selected?(ref)
        ref.equal?(current_ref)
      end

      def ref_path(ref)
        @destinations.fetch(ref.name) { helpers.repository_branch_path(repository.user.username, repository.slug, ref.name) }
      end

      # The selected ref first, the rest by latest commit.
      def options
        others = refs.reject { |ref_| selected?(ref_) }.sort_by { |ref_| [-ref_.commit.authored_at.to_i, ref_.name] }
        [current_ref, *others].compact
      end

      def updated(ref)
        t("repositories.branch_menu.updated", time: short_ago(ref.commit.authored_at))
      end

      def short_ago(time)
        seconds = Time.current - time
        scope = "repositories.branch_menu.short_ago"
        if seconds < 1.hour then t("#{scope}.minutes", count: [(seconds / 1.minute).floor, 1].max)
        elsif seconds < 1.day then t("#{scope}.hours", count: (seconds / 1.hour).floor)
        elsif seconds < 30.days then t("#{scope}.days", count: (seconds / 1.day).floor)
        elsif seconds < 365.days then t("#{scope}.months", count: (seconds / 30.days).floor)
        else t("#{scope}.years", count: (seconds / 365.days).floor)
        end
      end

      def row_classes(ref)
        base = "flex h-9 flex-none items-center gap-2.5 rounded-full pr-2.5 pl-1.5 text-[13px] outline-none"
        selected?(ref) ? "#{base} bg-lime font-semibold text-on-lime" : "#{base} data-active:bg-field"
      end
    end
  end
end
