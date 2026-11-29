require "test_helper"

class Molecules::PathBreadcrumb::ComponentTest < ViewComponent::TestCase
  test "links every folder and marks the last segment as current" do
    node = render_inline(Molecules::PathBreadcrumb::Component.new(repository: repositories(:meelting), ref: "dev", path: "app/models/user.rb", id: "crumbs"))

    assert_equal ["/ada/repositories/meelting?ref=dev", "/ada/repositories/meelting/tree/app?ref=dev", "/ada/repositories/meelting/tree/app/models?ref=dev"], node.css("#crumbs a").map { it["href"] }
    assert_equal "user.rb", node.css("[aria-current=page]").text
  end

  test "keeps the default branch out of urls" do
    node = render_inline(Molecules::PathBreadcrumb::Component.new(repository: repositories(:meelting), ref: "main", path: "README.md"))

    assert_equal ["/ada/repositories/meelting"], node.css("nav a").map { it["href"] }
  end

  test "adds a trailing slash for folders" do
    node = render_inline(Molecules::PathBreadcrumb::Component.new(repository: repositories(:meelting), ref: "main", path: "app", trailing_slash: true))

    assert_equal "meelting/app/", node.text.gsub(/\s+/, "")
  end
end
