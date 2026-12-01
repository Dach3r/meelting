module Atoms
  module AssigneeAvatar
    # Task assignee: the owner as a lime initial, an agent as a bot glyph, nobody as a dashed placeholder.
    class Component < ViewComponent::Base
      def initialize(assignee:, size: 24, **html_options)
        @assignee = assignee
        @size = size
        @html_options = html_options
      end

      def call
        tag.span content_for_assignee, **@html_options.except(:class), class: class_names("inline-grid flex-none place-items-center rounded-full font-bold", tone, @html_options[:class]),
                 style: "width:#{@size}px;height:#{@size}px;font-size:#{(@size * 0.45).round}px", role: "img", "aria-label": label, title: label
      end

      private

      def label
        @assignee.try(:name) || @assignee.try(:full_name) || I18n.t("tasks.unassigned")
      end

      def tone
        case @assignee
        when User then "bg-lime text-on-lime"
        when Agent then "bg-chip text-muted"
        else "border border-dashed border-[var(--color-dashed)] text-faint"
        end
      end

      def content_for_assignee
        case @assignee
        when User then @assignee.full_name.to_s[0].to_s.upcase
        when Agent then render(Atoms::Icon::Component.new(name: :bot, class: "size-[60%]", "stroke-width": 1.7))
        else "?"
        end
      end
    end
  end
end
