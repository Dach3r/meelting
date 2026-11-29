require "test_helper"

class Molecules::FileFinder::ComponentTest < ViewComponent::TestCase
  test "wires the paths endpoint and blob url template for the ref" do
    node = render_inline(Molecules::FileFinder::Component.new(repository: repositories(:meelting), ref: "feature"))
    finder = node.css("#file_finder").first

    assert_equal "/ada/repositories/meelting/paths?ref=feature", finder["data-file-finder-url-value"]
    assert_equal "/ada/repositories/meelting/blob/__path__?ref=feature", finder["data-file-finder-template-value"]
    assert_equal "Go to file", node.css("dialog input").attr("placeholder").value
    assert_equal "Go to file", node.css("button[data-file-finder-target=trigger]").attr("aria-label").value
    assert_equal "/ada/repositories/meelting/preview/__path__?ref=feature", finder["data-file-finder-preview-template-value"]
    assert_equal "No preview available", finder["data-file-finder-no-preview-value"]
    assert_equal %w[↑ ↓ ↵ esc], node.css("dialog kbd").map(&:text)
    assert_equal "feature", node.css("dialog label span").text.strip
  end
end
