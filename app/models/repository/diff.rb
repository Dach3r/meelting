class Repository
  class Diff
    Line = Data.define(:kind, :before, :after, :text)
    FileChange = Data.define(:path, :previous_path, :added, :removed, :lines) do
      def anchor_id
        "diff-#{Digest::SHA256.hexdigest(path)}"
      end

      def markdown?
        Repository::Blob::MARKDOWN_EXTENSIONS.include?(File.extname(path).downcase)
      end

      def deleted?
        lines.any? { |line| line.kind == :note && line.text.start_with?("deleted file mode ") }
      end

      def text_patch?
        lines.any? { |line| line.kind == :hunk }
      end
    end

    attr_reader :files, :truncated

    def initialize(output, truncated:)
      @truncated = truncated
      statistics, patch = output.split("\0\0", 2)
      @files = patch ? parse_files(statistics, patch) : []
    end

    def file_tree
      root = { folders: {}, files: [] }
      files.each do |file|
        segments = file.path.split("/")
        name = segments.pop
        directory = segments.reduce(root) do |node, folder|
          node[:folders][folder] ||= { folders: {}, files: [] }
        end
        directory[:files] << [name, file]
      end
      root
    end

    private

    def parse_files(statistics, patch)
      entries = statistics.split("\0")
      sections = patch.split(/^diff --git /).drop(1)
      files = []
      until entries.empty?
        entry = entries.shift
        added, removed, path = entry.split("\t", 3)
        previous_path = nil
        if path.empty?
          previous_path = clean(entries.shift)
          path = entries.shift
        end

        section = sections[files.size]
        files << FileChange.new(clean(path), previous_path, line_count(added), line_count(removed), parse_lines(section))
      end
      files
    end

    def parse_lines(section)
      return [] unless section

      before = after = nil
      lines = []
      clean(section).each_line.drop(1).each do |raw|
        text = raw.chomp
        if (hunk = /\A@@ -(\d+)(?:,\d+)? \+(\d+)(?:,\d+)? @@/.match(text))
          before, after = hunk.captures.map(&:to_i)
          lines << Line.new(:hunk, nil, nil, text)
        elsif before && text.start_with?("+", "-", " ")
          lines << Line.new({ "+" => :addition, "-" => :deletion, " " => :context }.fetch(text[0]),
                            (before unless text.start_with?("+")), (after unless text.start_with?("-")), text)
          before += 1 unless text.start_with?("+")
          after += 1 unless text.start_with?("-")
        elsif !text.start_with?("index ", "--- ", "+++ ")
          lines << Line.new(:note, nil, nil, text)
        end
      end
      lines
    end

    def clean(bytes)
      bytes.dup.force_encoding(Encoding::UTF_8).scrub
    end

    def line_count(value)
      value.to_i if value != "-"
    end
  end
end
