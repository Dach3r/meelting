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

      # The track runs between the centres of the first and last dots, which sit on the container edges.
      def fill_width
        "calc((100% - 10px) * #{current_index.fdiv(STEPS.size - 1)})"
      end

      def alignment(index)
        if index.zero? then "items-start text-left"
        elsif index == STEPS.size - 1 then "items-end text-right"
        else "items-center text-center"
        end
      end
    end
  end
end
