module Molecules
  module ConfirmationDialog
    class Component < ViewComponent::Base
      renders_one :fields

      def initialize(id:, title:, message:, trigger_label:, confirm_label:, url:, method:, destructive: false, trigger_icon: nil, trigger_class: nil, trigger_describedby: nil)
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
      end

      private

      attr_reader :id, :title, :message, :trigger_label, :trigger_icon, :trigger_describedby, :confirm_label, :url, :method

      def trigger_classes
        return @trigger_class if @trigger_class

        class_names("inline-flex cursor-pointer items-center gap-2 rounded-full border px-4 py-2.5 text-sm font-semibold transition-colors",
          @destructive ? "border-danger/40 bg-danger-soft text-danger hover:border-danger hover:bg-danger/20" : "border-line text-ink hover:bg-raised")
      end

      def confirm_classes
        class_names("nb-btn px-4 text-sm disabled:opacity-50",
          @destructive ? "border-danger/40 bg-danger-soft text-danger hover:border-danger" : "bg-lime text-on-lime hover:bg-lime/85")
      end
    end
  end
end
