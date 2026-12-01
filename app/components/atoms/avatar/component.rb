require "zlib"

module Atoms
  module Avatar
    # Initials of a commit author on a colour picked from the name, so one person keeps one colour.
    class Component < ViewComponent::Base
      COLORS = %w[bg-lime bg-info-soft bg-warn bg-forest-soft bg-danger-bright].freeze

      def initialize(name:, label: name, **html_options)
        @name = name.to_s
        @label = label.to_s
        @html_options = html_options
      end

      def call
        tag.span initials, **@html_options, class: class_names("inline-grid size-5 flex-none place-items-center rounded-full text-[9px] font-bold text-on-lime", color, @html_options[:class]),
                           role: "img", "aria-label": @label, title: @label
      end

      private

      def initials
        @name.split.first(2).map { |word_| word_[0] }.join.upcase.presence || "?"
      end

      def color
        COLORS[Zlib.crc32(@name) % COLORS.size]
      end
    end
  end
end
