require "test_helper"

class Molecules::PathActions::ComponentTest < ViewComponent::TestCase
  test "copies the path and downloads the ref as zip and tar.gz" do
    node = render_inline(Molecules::PathActions::Component.new(repository: repositories(:meelting), ref: "dev", path: "app/models"))

    assert_equal "app/models", node.css("[data-clipboard-target=source]").text
    assert_equal ["/ada/repositories/meelting/archive/dev.zip", "/ada/repositories/meelting/archive/dev.tar.gz"], node.css("a[data-archive]").map { it["href"] }
    assert_equal ["Descargar ZIP", "Descargar tar.gz"], node.css("a[data-archive]").map { it.text.strip }
  end

  test "has no copy action at the root" do
    node = render_inline(Molecules::PathActions::Component.new(repository: repositories(:meelting), ref: "main", path: ""))

    assert_empty node.css("[data-controller=clipboard]")
  end
end
