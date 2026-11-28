require "test_helper"

class Molecules::FileFinder::ComponentTest < ViewComponent::TestCase
  test "wires the paths endpoint and blob url template for the ref" do
    node = render_inline(Molecules::FileFinder::Component.new(repository: repositories(:meelting), ref: "feature"))
    finder = node.css("#file_finder").first

    assert_equal "/ada/repositories/meelting/paths?ref=feature", finder["data-file-finder-url-value"]
    assert_equal "/ada/repositories/meelting/blob/__path__?ref=feature", finder["data-file-finder-template-value"]
    assert_equal "Ir a archivo", node.css("input").attr("placeholder").value
  end
end
