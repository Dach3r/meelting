require "test_helper"

class Organisms::EmptyRepository::ComponentTest < ViewComponent::TestCase
  setup { @repository = repositories(:public_notes) }

  test "shows the owner, the slug, the empty message and the default branch" do
    node = render_inline(Organisms::EmptyRepository::Component.new(repository: @repository))

    assert_equal "alan / notes", node.at_css("#empty_repository > div p").text
    assert_equal "This repository has no code yet.", node.at_css("#empty_repository_title").text
    assert_equal "/alan", node.at_css("#empty_repository > div p a")["href"]
    assert_equal "no code yet.", node.at_css("#empty_repository_title .text-lime").text
    assert_includes node.at_css("#empty_repository > div:last-child").text, "main · no commits"
    assert_equal "empty_repository_title", node.at_css("section")["aria-labelledby"]
  end
end
