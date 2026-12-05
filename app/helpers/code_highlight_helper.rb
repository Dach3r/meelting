module CodeHighlightHelper
  def highlight_source_lines(source, lexer)
    formatter = Rouge::Formatters::HTML.new
    lines = [+""]
    lexer.lex(source).each do |token_, value_|
      value_.each_line do |chunk_|
        lines.last << formatter.span(token_, chunk_.chomp) unless chunk_ == "\n"
        lines << +"" if chunk_.end_with?("\n")
      end
    end
    lines.last.empty? ? lines[0...-1] : lines
  end

  def highlight_file_source(path:, source:)
    return plain_source_lines(source) if source.bytesize > Repository::Blob::MAX_TEXT_BYTES

    lexer = source_lexer(path, source)
    lexer ? highlight_source_lines(source, lexer).map(&:html_safe) : plain_source_lines(source) # rubocop:disable Rails/OutputSafety
  end

  def highlight_diff_lines(file, lines)
    highlighted = lines.map(&:text)
    sample = lines.filter_map { |line_| line_.text[1..] if line_.after || line_.before }.join("\n")
    after_lexer = source_lexer(file.path, sample)
    before_lexer = file.previous_path ? source_lexer(file.previous_path, sample) : after_lexer
    return highlighted unless before_lexer || after_lexer

    lines.each_with_index.slice_before { |line_, _| line_.kind == :hunk }.each do |hunk|
      after = hunk.select { |line_, _| line_.after }
      before = hunk.select { |line_, _| line_.before }
      highlight_diff_side(after, after_lexer, highlighted)
      highlight_diff_side(before, before_lexer, highlighted, deletions_only: true)
    end
    highlighted
  end

  private

  def source_lexer(path, source)
    lexer = Rouge::Lexer.guess(filename: path, source: source.byteslice(0, Repository::Blob::SNIFF_BYTES).scrub)
    lexer unless lexer == Rouge::Lexers::PlainText
  rescue Rouge::Guesser::Ambiguous
    nil
  end

  def plain_source_lines(source)
    source.each_line.map { |line_| ERB::Util.html_escape(line_.chomp) }
  end

  def highlight_diff_side(rows, lexer, highlighted, deletions_only: false)
    return if lexer.nil? || rows.empty?
    return if deletions_only && rows.none? { |line_, _| line_.kind == :deletion }

    source = rows.map { |line_, _| "#{line_.text[1..]}\n" }.join
    html = highlight_source_lines(source, lexer)
    rows.each_with_index do |(line_, index), position|
      next if deletions_only && line_.kind != :deletion
      next unless html[position]

      highlighted[index] = safe_join([line_.text[0], html[position].html_safe]) # rubocop:disable Rails/OutputSafety
    end
  end
end
