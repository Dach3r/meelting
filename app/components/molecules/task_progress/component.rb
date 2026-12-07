module Molecules
  module TaskProgress
    # The journey of a task through its three main steps. Blocked and canceled tasks leave the track.
    class Component < ViewComponent::Base
      STEPS = %w[to_do in_progress completed].freeze

      def initialize(status:)
        @status = status.to_s
      end

      private

      attr_reader :status

      def track?
        STEPS.include?(status)
      end

      def current_index
        STEPS.index(status)
      end

      def step_state(step)
        index = STEPS.index(step)
        if index < current_index then :done
        elsif index == current_index then :current
        else :upcoming
        end
      end

      def dot_classes(state)
        case state
        when :done then "bg-lime"
        when :current then "bg-lime ring-4 ring-lime/25"
        else "bg-chip"
        end
      end

      def label_classes(state)
        state == :current ? "font-semibold text-ink" : "font-medium text-muted"
      end

      def fill_width
        "#{current_index * 100.0 / STEPS.size}%"
      end
    end
  end
end
