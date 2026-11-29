module Molecules
  module PathBreadcrumb
    class Component < ViewComponent::Base
      SIZES = { folder: "h-[38px] text-base [&_li>*]:py-0", file: "h-[38px] text-base [&_li>*]:py-0" }.freeze

      def initialize(repository:, ref:, path:, size: :folder, trailing_slash: false, **html_options)
        @repository = repository
        @ref = ref
        @path = path.to_s
        @size = size
        @trailing_slash = trailing_slash
        @html_options = html_options
      end

      private

      attr_reader :repository, :ref, :size, :trailing_slash, :html_options

      def segments
        @segments ||= @path.split("/")
      end

      def segment_path(index)
        helpers.repository_code_path(repository, ref: ref, path: segments[0..index].join("/"))
      end
    end
  end
end
