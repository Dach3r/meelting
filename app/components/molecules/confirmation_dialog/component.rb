module Molecules
  module ConfirmationDialog
    class Component < ViewComponent::Base
      renders_one :fields

      def initialize(id:, title:, message:, trigger_label:, confirm_label:, url:, method:, destructive: false)
        @id = id
        @title = title
        @message = message
        @trigger_label = trigger_label
        @confirm_label = confirm_label
        @url = url
        @method = method
        @destructive = destructive
      end

      private

      attr_reader :id, :title, :message, :trigger_label, :confirm_label, :url, :method

      def trigger_classes
        class_names("cursor-pointer rounded-full border px-4 py-2.5 text-sm font-semibold",
          @destructive ? "border-danger/30 text-danger hover:bg-danger-soft" : "border-line text-ink hover:bg-raised")
      end

      def confirm_classes
        class_names("h-11 cursor-pointer rounded-full px-5 text-sm font-semibold disabled:opacity-50",
          @destructive ? "bg-danger-soft text-danger hover:ring-1 hover:ring-danger" : "bg-lime text-on-lime hover:bg-lime/85")
      end
    end
  end
end
