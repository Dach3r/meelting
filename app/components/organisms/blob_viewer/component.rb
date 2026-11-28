module Organisms
  module BlobViewer
    class Component < ViewComponent::Base
      def initialize(repository:, blob:, ref:)
        @repository = repository
        @blob = blob
        @ref = ref
      end

      private

      attr_reader :repository, :blob, :ref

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
          formatter = Rouge::Formatters::HTML.new
          lines = [+""]
          lexer.lex(blob.text).each do |token_, value_|
            value_.each_line do |chunk_|
              lines.last << formatter.span(token_, chunk_.chomp) unless chunk_ == "\n"
              lines << +"" if chunk_.end_with?("\n")
            end
          end
          lines.last.empty? ? lines[0...-1] : lines
        end
        html.map(&:html_safe) # rubocop:disable Rails/OutputSafety
      end
    end
  end
end
