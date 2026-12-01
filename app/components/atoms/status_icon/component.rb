module Atoms
  module StatusIcon
    class Component < ViewComponent::Base
      COLORS = {
        "to_do" => "text-faint",
        "in_progress" => "text-info",
        "blocked" => "text-danger",
        "completed" => "text-lime",
        "canceled" => "text-faint"
      }.freeze

      def initialize(status:, size: 16, **html_options)
        @status = status.to_s
        @size = size
        @html_options = html_options
        raise KeyError, "unknown status: #{@status}" unless COLORS.key?(@status)
      end

      private

      attr_reader :status, :size, :html_options

      def label
        I18n.t("tasks.statuses.#{status}")
      end

      def classes
        class_names("flex-none", COLORS.fetch(status), html_options[:class])
      end
    end
  end
end
