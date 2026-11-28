require "csv"

class Repository
  # One file at a commit, classified by how the blob view should present it.
  class Blob
    MAX_TEXT_BYTES = 1.megabyte
    SNIFF_BYTES = 8.kilobytes
    TABLE_MAX_ROWS = 1_000
    MEDIA_TYPES = {
      image: %w[image/png image/jpeg image/gif image/webp image/avif image/svg+xml image/bmp image/x-icon image/vnd.microsoft.icon],
      pdf: %w[application/pdf],
      video: %w[video/mp4 video/webm video/ogg video/quicktime],
      audio: %w[audio/mpeg audio/ogg audio/wav audio/x-wav audio/flac audio/x-flac audio/webm audio/mp4]
    }.freeze
    TABLE_SEPARATORS = { ".csv" => ",", ".tsv" => "\t" }.freeze
    MARKDOWN_EXTENSIONS = %w[.md .markdown .mdown .mkd].freeze

    Table = Data.define(:rows, :truncated)

    attr_reader :path, :bytes

    def initialize(path:, bytes:)
      @path = path
      @bytes = bytes.b
    end

    def name
      File.basename(path)
    end

    def size
      bytes.bytesize
    end

    def mime_type
      @mime_type ||= Marcel::MimeType.for(StringIO.new(bytes), name: name)
    end

    def kind
      @kind ||= media_kind || text_kind
    end

    def media?
      MEDIA_TYPES.key?(kind)
    end

    def text?
      %i[text markdown table].include?(kind)
    end

    def digest
      @digest ||= Digest::SHA256.hexdigest(bytes)
    end

    def lexer
      return @lexer if defined?(@lexer)

      guess = Rouge::Lexer.guess(filename: name, source: text.byteslice(0, SNIFF_BYTES).scrub)
      @lexer = guess unless guess == Rouge::Lexers::PlainText
    end

    def text
      @text ||= bytes.dup.force_encoding(Encoding::UTF_8).scrub
    end

    def lines
      @lines ||= text.lines.map(&:chomp)
    end

    def table
      @table ||= begin
        rows = []
        CSV.parse(text, col_sep: TABLE_SEPARATORS.fetch(extension), liberal_parsing: true) do |row_|
          break if rows.size > TABLE_MAX_ROWS

          rows << row_
        end
        Table.new(rows.first(TABLE_MAX_ROWS), rows.size > TABLE_MAX_ROWS)
      rescue CSV::MalformedCSVError
        nil
      end
    end

    private

    def extension
      File.extname(name).downcase
    end

    def media_kind
      MEDIA_TYPES.find { |_kind, types_| types_.include?(mime_type) }&.first
    end

    def text_kind
      return :binary if binary?
      return :too_large if size > MAX_TEXT_BYTES
      return :markdown if MARKDOWN_EXTENSIONS.include?(extension)
      return :table if TABLE_SEPARATORS.key?(extension) && table

      :text
    end

    # Same heuristic as git: a NUL byte near the start means binary.
    def binary?
      bytes.byteslice(0, SNIFF_BYTES).include?("\0")
    end
  end
end
