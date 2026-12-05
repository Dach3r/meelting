module Organisms
  module FileTree
    class Component < ViewComponent::Base
      PANEL_CLASSES = {
        browser: "hidden w-[300px] flex-none lg:w-[var(--file-tree-width,300px)] flex-col border-r border-line pb-[22px] lg:flex lg:min-h-0 lg:self-stretch lg:overflow-y-auto lg:overscroll-contain",
        commit_diff: "min-w-0 flex-none border-b border-line bg-surface pb-[22px] lg:flex lg:min-h-0 lg:w-[var(--file-tree-width,300px)] lg:flex-col lg:self-stretch lg:overflow-y-auto lg:overscroll-contain lg:border-r lg:border-b-0",
        pull_request: "min-w-0 flex-none border-b border-line pb-[22px] xl:w-[var(--file-tree-width,300px)] xl:overflow-y-auto xl:overscroll-contain xl:border-r xl:border-b-0"
      }.freeze

      CONTENT_PADDING = "px-3.5"

      NAVIGATION_CLASSES = {
        browser: "mt-1 flex min-w-0 flex-col gap-px pr-3.5 pl-0.5",
        commit_diff: "mt-1 max-h-64 overflow-y-auto #{CONTENT_PADDING} lg:max-h-none lg:overflow-visible",
        pull_request: "mt-1 max-h-64 overflow-y-auto #{CONTENT_PADDING} xl:max-h-none xl:overflow-visible"
      }.freeze

      def initialize(nodes:, layout: :browser, label: nil, repository: nil, ref: nil, refs: [], owner: false, edit_files: false)
        @nodes = nodes
        @layout = layout
        @label = label
        @repository = repository
        @ref = ref
        @edit_files = edit_files
      end

      private

      attr_reader :nodes, :repository, :ref, :edit_files

      def browser?
        @layout == :browser
      end

      def commit_diff?
        @layout == :commit_diff
      end

      def filter_controller
        browser? ? "repository-file-filter" : "diff-files"
      end

      def resize_visibility
        @layout == :pull_request ? "xl:block" : "lg:block"
      end

      def panel_attributes
        attributes = { id: ("file_tree" unless commit_diff?), class: PANEL_CLASSES.fetch(@layout) }
        if browser?
          attributes[:data] = {
            controller: filter_controller,
            repository_file_filter_url_value: paths_url,
            repository_file_filter_file_url_value: file_url_template
          }
        end
        attributes
      end

      def navigation_attributes
        attributes = { class: NAVIGATION_CLASSES.fetch(@layout), aria: { label: @label || t("repositories.file_tree.label") } }
        attributes[:data] = { controller: "file-tree", repository_file_filter_target: "tree" } if browser?
        attributes
      end

      def empty_attributes
        {
          hidden: true,
          role: ("status" unless commit_diff?),
          class: "px-4 py-2 text-xs text-muted",
          data: { "#{filter_controller}-target" => "empty" }
        }
      end

      def paths_url
        helpers.repository_revision_path(repository, ref, :repository_paths_path, :repository_commit_paths_path)
      end

      def file_url_template
        helpers.repository_file_link_path(repository, "__path__", ref: ref, edit: edit_files)
      end
    end
  end
end
