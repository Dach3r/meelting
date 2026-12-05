module Molecules
  module DraftCard
    class Component < ViewComponent::Base
      PREVIEW_BARS = %w[w-[55%] w-[80%] w-[38%] w-[66%]].freeze

      def initialize(draft:, href:, discard_url:)
        @draft = draft
        @href = href
        @discard_url = discard_url
      end

      private

      def title
        @draft.title.presence || t("tasks.drafts.untitled")
      end

      def creator_name
        @draft.user.full_name.presence || "@#{@draft.user.username}"
      end

      def position
        @draft.wizard_step_position
      end

      def step_label
        t("tasks.sections.#{@draft.wizard_step}")
      end

      def next_step_label
        t("tasks.drafts.next_step", step: t("tasks.sections.#{@draft.wizard_next_step}")) if @draft.wizard_next_step
      end

      def segments
        Task::WIZARD_STEPS.each_index.map { |index| index <= position ? "bg-lime" : "bg-chip" }
      end
    end
  end
end
