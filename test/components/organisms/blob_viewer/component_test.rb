require "test_helper"

class Organisms::BlobViewer::ComponentTest < ViewComponent::TestCase
  def render_blob(path, bytes)
    render_inline(Organisms::BlobViewer::Component.new(repository: repositories(:meelting), blob: Repository::Blob.new(path: path, bytes: bytes), ref: "main"))
  end

  test "text gets escaped, numbered lines" do
    node = render_blob("a.html", "<b>x</b>\n\nend")

    assert_equal %w[L1 L2 L3], node.css("#blob tr").map { it["id"] }
    assert_includes node.to_html, "&lt;b&gt;x&lt;/b&gt;"
  end

  test "code is highlighted per line" do
    node = render_blob("app.rb", "def x\n  # <hi>\nend\n")

    assert_equal %w[L1 L2 L3], node.css("#blob tr").map { it["id"] }
    assert_equal "def", node.css("#L1 span.k").text
    assert_equal "# <hi>", node.css("#L2 span.c1").text
  end

  test "multi-line tokens are split across lines" do
    node = render_blob("app.rb", "=begin\na\n=end\nx = 1\n")

    assert_equal 4, node.css("#blob tr").size
    assert_equal "a", node.css("#L2 td:last-child").text
  end

  test "markdown has a preview and a code view" do
    node = render_blob("README.md", "# Hi\n")

    assert_equal "Hi", node.css(".markdown-body h1").text
    assert_equal 1, node.css("#blob-mode-preview[checked]").size
    assert_equal 1, node.css("#L1").size
  end

  test "the mode toggle selector targets the code radio id" do
    node = render_blob("README.md", "# Hi\n")

    assert_equal 1, node.css("#blob-mode-code").size
    assert_includes node.css(".markdown-body").first["class"], "group-has-[#blob-mode-code:checked]:hidden"
  end

  test "truncated tables say so" do
    node = render_blob("a.csv", "n\n" + (1..Repository::Blob::TABLE_MAX_ROWS + 1).map(&:to_s).join("\n"))

    assert_equal 1, node.css("#blob_truncated").size
  end
end
