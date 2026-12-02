module Molecules
  module ConfirmationDialog
    class Component < ViewComponent::Base
      TONES = {
        danger: { text: "text-danger", bg: "bg-danger/15", ring: "border-danger/30", confirm: "border-danger/40 bg-danger-soft text-danger hover:border-danger", icon: :triangle_alert },
        warning: { text: "text-warn", bg: "bg-warn/15", ring: "border-warn/30", confirm: "border-warn/40 bg-warn/10 text-warn hover:border-warn", icon: :triangle_alert },
        info: { text: "text-lime-deep dark:text-lime", bg: "bg-lime/15", ring: "border-lime-deep/30 dark:border-lime/30", confirm: "border-lime-deep/40 bg-lime/10 text-lime-deep hover:border-lime-deep dark:border-lime/40 dark:text-lime dark:hover:border-lime", icon: :info },
        success: { text: "text-lime-deep", bg: "bg-lime/20", ring: "border-lime-deep/30", confirm: "bg-lime text-on-lime hover:bg-lime/85", icon: :circle_check }
      }.freeze

      renders_one :fields

      def initialize(id:, title:, message:, trigger_label:, confirm_label:, url:, method:, destructive: false, tone: nil, icon: nil, trigger_icon: nil, trigger_class: nil, trigger_describedby: nil)
        @id = id
        @title = title
        @message = message
        @trigger_label = trigger_label
        @trigger_icon = trigger_icon
        @trigger_class = trigger_class
        @trigger_describedby = trigger_describedby
        @confirm_label = confirm_label
        @url = url
        @method = method
        @destructive = destructive
        @tone = tone || (destructive ? :danger : :info)
        @icon = icon
      end

      private

      attr_reader :id, :title, :message, :trigger_label, :trigger_icon, :trigger_describedby, :confirm_label, :url, :method

      def tone_classes
        TONES.fetch(@tone)
      end

      def icon_name
        @icon || tone_classes[:icon]
      end

      def trigger_classes
        return @trigger_class if @trigger_class

        class_names("inline-flex cursor-pointer items-center gap-2 rounded-full border px-4 py-2.5 text-sm font-semibold transition-colors",
          @destructive ? "border-danger/40 bg-danger-soft text-danger hover:border-danger hover:bg-danger/20" : "border-line text-ink hover:bg-raised")
      end

      def confirm_classes
        class_names("nb-btn px-4 text-sm disabled:opacity-50", tone_classes[:confirm])
      end
    end
  end
end
