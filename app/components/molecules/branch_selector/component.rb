module Molecules
  module BranchSelector
    class Component < ViewComponent::Base
      def initialize(form:, branches:, source:, target:, live_check: false)
        @form = form
        @branches = branches
        @selection = { source_branch: source, target_branch: target }
        @live_check = live_check
      end

      private

      def check_attributes(attribute)
        return {} unless @live_check

        {
          data: { action: "change->pull-request-branches#check",
                  pull_request_branches_target: attribute == :source_branch ? "source" : "destination" },
          aria: { describedby: "pull_request_branch_check" }
        }
      end
    end
  end
end
