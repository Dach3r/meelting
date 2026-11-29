module Molecules
  module BranchMenu
    class Component < ViewComponent::Base
      KINDS = %i[branch tag].freeze

      def initialize(repository:, current:, refs:, owner: false)
        @repository = repository
        @current = current
        @refs = refs
        @owner = owner
      end

      private

      attr_reader :repository, :current, :refs, :owner

      def current_ref
        @current_ref ||= refs.find { |ref_| ref_.name == current && !ref_.tag? } || refs.find { |ref_| ref_.name == current }
      end

      def current_kind
        current_ref&.tag? ? :tag : :branch
      end

      def selected?(ref)
        ref.equal?(current_ref)
      end

      def count(kind)
        refs.count { |ref_| ref_.kind == kind }
      end

      def ref_path(ref)
        helpers.repository_code_path(repository, ref: ref.name)
      end

      def ago(commit)
        t("repositories.code.ago", time: helpers.time_ago_in_words(commit.authored_at))
      end

      def row_classes(ref)
        base = "flex h-10 flex-none items-center gap-2.5 rounded-full pr-3 pl-[5px] text-[13px] outline-none"
        selected?(ref) ? "#{base} bg-lime font-semibold text-on-lime" : "#{base} data-active:bg-field"
      end

      def icon_classes(ref)
        base = "grid size-[30px] flex-none place-items-center rounded-full"
        selected?(ref) ? "#{base} bg-on-lime text-lime" : "#{base} bg-raised text-muted"
      end
    end
  end
end
