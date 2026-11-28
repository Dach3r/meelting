module Molecules
  module PathBreadcrumb
    class Component < ViewComponent::Base
      SIZES = { toolbar: "px-2 text-[13px]", page: "text-[15px]" }.freeze

      def initialize(repository:, ref:, path:, size: :toolbar, **html_options)
        @repository = repository
        @ref = ref
        @path = path
        @size = size
        @html_options = html_options
      end

      private

      attr_reader :repository, :ref, :size, :html_options

      def segments
        @segments ||= @path.split("/")
      end

      def segment_path(index)
        helpers.repository_code_path(repository, ref: ref, path: segments[0..index].join("/"))
      end
    end
  end
end
