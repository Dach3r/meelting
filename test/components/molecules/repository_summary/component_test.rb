require "test_helper"

class Molecules::RepositorySummary::ComponentTest < ViewComponent::TestCase
  test "row shows name, visibility, description, license, branch and activity" do
    repository = repositories(:meelting)
    repository.pushed_at = 3.hours.ago
    node = render_inline(Molecules::RepositorySummary::Component.new(repository: repository, href: "/ada/repositories/meelting"))

    assert_equal "/ada/repositories/meelting", node.css("a").first["href"]
    assert_includes node.text, "Private"
    assert_includes node.text, repository.description
    assert_includes node.text, repository.license.name
    assert_includes node.text, "main"
    assert_includes node.text, "Updated about 3 hours ago"
  end

  test "card without href shows a plain name and leaves the license out" do
    repository = repositories(:meelting)
    node = render_inline(Molecules::RepositorySummary::Component.new(repository: repository, variant: :card))

    assert_empty node.css("a")
    assert_not_includes node.text, repository.license.name
    assert_includes node.css("li").first["class"], "rounded-[18px]"
  end
end
