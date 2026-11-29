module Molecules
  module PathBreadcrumb
    class Component < ViewComponent::Base
      def initialize(repository:, ref:, path:, trailing_slash: false, **html_options)
        @repository = repository
        @ref = ref
        @path = path.to_s
        @trailing_slash = trailing_slash
        @html_options = html_options
      end

      private

      attr_reader :repository, :ref, :trailing_slash, :html_options

      def segments
        @segments ||= @path.split("/")
      end

      def segment_path(index)
        helpers.repository_code_path(repository, ref: ref, path: segments[0..index].join("/"))
      end
    end
  end
end
