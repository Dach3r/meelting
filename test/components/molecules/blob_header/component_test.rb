require "test_helper"

class Molecules::BlobHeader::ComponentTest < ViewComponent::TestCase
  test "text files show lines, size and copy" do
    blob = Repository::Blob.new(path: "docs/a.txt", bytes: "a\nb\n")
    node = render_inline(Molecules::BlobHeader::Component.new(repository: repositories(:meelting), blob: blob, ref: "feature"))

    assert_includes node.css("#blob_header").text, "2 líneas"
    assert_includes node.css("#blob_header").text, "2 de código"
    assert_equal "a\nb\n", node.css("textarea[data-clipboard-target=source]").text
    assert_equal "/ada/repositories/meelting/raw/docs/a.txt?ref=feature", node.css("#blob_raw").attr("href").value
  end

  test "media files have no line count or copy" do
    blob = Repository::Blob.new(path: "a.pdf", bytes: "%PDF-1.4\n")
    node = render_inline(Molecules::BlobHeader::Component.new(repository: repositories(:meelting), blob: blob, ref: "main"))

    assert_not_includes node.text, "línea"
    assert_empty node.css("[data-controller=clipboard]")
    assert_equal "/ada/repositories/meelting/raw/a.pdf?download=1", node.css("#blob_download").attr("href").value
  end

  test "code shows its language as a chip and counts only non-blank lines as code" do
    blob = Repository::Blob.new(path: "a.rb", bytes: "class A\n\nend\n")
    node = render_inline(Molecules::BlobHeader::Component.new(repository: repositories(:meelting), blob: blob, ref: "main"))

    assert_equal "Ruby", node.css(".nb-chip").text
    assert_includes node.css("#blob_header").text, "3 líneas"
    assert_includes node.css("#blob_header").text, "2 de código"
  end
end
