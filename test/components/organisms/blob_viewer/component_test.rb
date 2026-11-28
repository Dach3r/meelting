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

  test "truncated tables say so" do
    node = render_blob("a.csv", "n\n" + (1..Repository::Blob::TABLE_MAX_ROWS + 1).map(&:to_s).join("\n"))

    assert_equal 1, node.css("#blob_truncated").size
  end
end
