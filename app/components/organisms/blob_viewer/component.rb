module Organisms
  module BlobViewer
    class Component < ViewComponent::Base
      def initialize(repository:, blob:, ref:, editable: false)
        @repository = repository
        @blob = blob
        @ref = ref
        @editable = editable
      end

      private

      attr_reader :repository, :blob, :ref, :editable

      def raw_path
        helpers.repository_raw_file_path(repository, blob.path, ref: ref)
      end

      def markdown
        Repositories::RenderMarkdown.call(blob.text, repository: repository, ref: ref, path: blob.path)
      end

      # Rouge HTML split per line so every line keeps its own number and anchor.
      def code_lines
        lexer = blob.lexer or return blob.lines
        html = Rails.cache.fetch(["blob_lines", blob.digest, lexer.tag]) do
          helpers.highlight_source_lines(blob.text, lexer)
        end
        html.map(&:html_safe) # rubocop:disable Rails/OutputSafety
      end
    end
  end
end
