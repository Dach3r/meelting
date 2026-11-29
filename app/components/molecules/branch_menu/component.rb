module Molecules
  module BranchMenu
    class Component < ViewComponent::Base
      KINDS = %i[branch tag].freeze
      DIVERGENCE_HALF = 32
      ACTIVITY_HEIGHT = 32
      AUTHORS_LIMIT = 5
      CHIP_TONES = {
        ok: "bg-lime-soft text-on-lime dark:bg-forest dark:text-lime",
        plain: "border border-line text-muted",
        warn: "bg-warn/15 text-warn"
      }.freeze

      def initialize(repository:, current:, refs:, owner: false)
        @repository = repository
        @current = current
        @refs = refs
        @owner = owner
      end

      private

      attr_reader :repository, :current, :refs, :owner

      def current_ref
        @current_ref ||= refs.find { |ref_| ref_.name == current && !ref_.tag? } || refs.find { |ref_| ref_.name == current }
      end

      def current_kind
        current_ref&.tag? ? :tag : :branch
      end

      def selected?(ref)
        ref.equal?(current_ref)
      end

      def count(kind)
        refs.count { |ref_| ref_.kind == kind }
      end

      def ref_path(ref)
        helpers.repository_code_path(repository, ref: ref.name)
      end

      def ago(commit)
        t("repositories.code.ago", time: helpers.time_ago_in_words(commit.authored_at))
      end

      # Branch rows grouped by recency, each group led by its header, then the tags.
      def options
        branches = refs.reject(&:tag?)
        grouped = Repositories::ListRefs::RECENCIES.flat_map do |recency_|
          members = branches.select { |ref_| ref_.recency == recency_ }
          members.empty? ? [] : [recency_, *members]
        end
        grouped + refs.select(&:tag?)
      end

      def divergence_width(count)
        max = @divergence_max ||= refs.select(&:compared?).flat_map { |ref_| [ref_.ahead, ref_.behind] }.max.to_i
        return 0 if count.zero? || max.zero?

        [(Math.log2(count + 1) / Math.log2(max + 1) * DIVERGENCE_HALF).round, 3].max
      end

      def activity_height(count, days)
        max = days.max
        count.zero? || max.zero? ? 2 : (count.to_f / max * ACTIVITY_HEIGHT).round.clamp(2, ACTIVITY_HEIGHT)
      end

      def chips(ref)
        [
          (selected?(ref) && [t("repositories.branch_menu.viewing"), CHIP_TONES[:ok]]),
          (ref.default && [t("repositories.branch_menu.default"), CHIP_TONES[:plain]]),
          (!ref.tag? && ref.recency == :inactive && [t("repositories.branch_menu.inactive"), CHIP_TONES[:warn]]),
          (ref.compared? && ["↑ #{ref.ahead}", CHIP_TONES[:ok]]),
          (ref.compared? && [t("repositories.branch_menu.behind", count: ref.behind, base: repository.default_branch), CHIP_TONES[ref.behind > 10 ? :warn : :plain]])
        ].compact_blank
      end

      def short_ago(time)
        seconds = Time.current - time
        scope = "repositories.branch_menu.short_ago"
        if seconds < 1.hour then t("#{scope}.minutes", count: [(seconds / 1.minute).floor, 1].max)
        elsif seconds < 1.day then t("#{scope}.hours", count: (seconds / 1.hour).floor)
        elsif seconds < 2.days then t("#{scope}.yesterday")
        elsif seconds < 30.days then t("#{scope}.days", count: (seconds / 1.day).floor)
        elsif seconds < 365.days then t("#{scope}.months", count: (seconds / 30.days).floor)
        else t("#{scope}.years", count: (seconds / 365.days).floor)
        end
      end

      def row_classes(ref)
        base = "flex h-9 flex-none items-center gap-2.5 rounded-full pr-3 pl-1.5 text-[13px] outline-none"
        selected?(ref) ? "#{base} bg-lime font-semibold text-on-lime" : "#{base} data-active:bg-field"
      end

      def icon_classes(ref)
        base = "grid size-6 flex-none place-items-center rounded-full"
        selected?(ref) ? "#{base} bg-on-lime text-lime" : "#{base} bg-raised text-muted"
      end
    end
  end
end
