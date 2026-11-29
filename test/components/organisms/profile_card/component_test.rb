require "test_helper"

class Organisms::ProfileCard::ComponentTest < ViewComponent::TestCase
  test "shows the identity and member date" do
    user = users(:one)
    user.created_at = Time.zone.local(2026, 3, 4)
    node = render_inline(Organisms::ProfileCard::Component.new(user: user, owner: false))

    assert_equal "Ada Lovelace", node.css("h1").text
    assert_equal "AL", node.css("span[aria-hidden]").first.text.strip
    assert_includes node.text, "Member since March 2026"
    assert_not_includes node.text, "repository"
    assert_empty node.css("a")
    assert_empty node.css("#profile_job_title, #profile_bio, #profile_country")
  end

  test "shows the bio and lists the job title, country, and membership details" do
    user = users(:one)
    user.country = countries(:colombia)
    user.bio = "Poetical science"
    user.job_title = "Mathematician"
    node = render_inline(Organisms::ProfileCard::Component.new(user: user, owner: false))

    assert_equal "Mathematician", node.css("#profile_job_title").text
    assert_equal "Poetical science", node.css("#profile_bio").text
    assert_equal %w[Mathematician Colombia], node.css("li").first(2).map { |item| item.text.strip }
    assert_includes node.css("li").last.text, "Member since"
  end

  test "offers the edit link to the owner" do
    node = render_inline(Organisms::ProfileCard::Component.new(user: users(:one), owner: true))

    assert_equal "/settings#profile", node.css("a").first["href"]
  end
end
