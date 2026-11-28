require "test_helper"

class Repository::BlobTest < ActiveSupport::TestCase
  def blob(path, bytes)
    Repository::Blob.new(path: path, bytes: bytes)
  end

  test "classifies media by content and name" do
    assert_equal :image, blob("a.png", "\x89PNG\r\n\x1A\n\x00\x00".b).kind
    assert_equal :image, blob("a.svg", %(<svg xmlns="http://www.w3.org/2000/svg"/>)).kind
    assert_equal :pdf, blob("a.pdf", "%PDF-1.4\n").kind
    assert_equal :video, blob("a.mp4", "\x00\x00\x00\x18ftypmp42".b).kind
    assert_equal :audio, blob("a.mp3", "ID3\x03\x00".b).kind
  end

  test "classifies text, tables, binaries and oversized text" do
    assert_equal :text, blob("app.rb", "puts 1\n").kind
    assert_equal :text, blob("LICENSE", "MIT\n").kind
    assert_equal :table, blob("a.csv", "a,b\n1,2\n").kind
    assert_equal :binary, blob("a.bin", "\x7FELF\x00".b).kind
    assert_equal :too_large, blob("a.txt", "a" * (Repository::Blob::MAX_TEXT_BYTES + 1)).kind
  end

  test "markdown files and code languages" do
    assert_equal :markdown, blob("docs/README.md", "# Hi\n").kind
    assert_equal Rouge::Lexers::Ruby, blob("app.rb", "puts 1\n").lexer
    assert_equal Rouge::Lexers::Ruby, blob("bin/tool", "#!/usr/bin/env ruby\nputs 1\n").lexer
    assert_nil blob("LICENSE", "MIT\n").lexer
  end

  test "malformed csv falls back to text" do
    assert_equal :text, blob("a.csv", %(a,"b\n1,2\n)).kind
  end

  test "tables are capped" do
    table = blob("a.csv", "n\n" + (1..Repository::Blob::TABLE_MAX_ROWS + 5).map(&:to_s).join("\n")).table

    assert table.truncated
    assert_equal Repository::Blob::TABLE_MAX_ROWS, table.rows.size
  end

  test "text is utf-8 and split into lines" do
    text = blob("a.txt", "uno\ndós\n\xFF\n".b)

    assert_equal ["uno", "dós", "�"], text.lines
    assert text.text?
  end
end
