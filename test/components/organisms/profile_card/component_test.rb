require "test_helper"

class Organisms::ProfileCard::ComponentTest < ViewComponent::TestCase
  test "shows the identity and member date" do
    user = users(:one)
    user.created_at = Time.zone.local(2026, 3, 4)
    node = render_inline(Organisms::ProfileCard::Component.new(user: user, owner: false))

    assert_equal "Ada Lovelace", node.css("h1").text
    assert_equal "AL", node.css("span[aria-hidden]").first.text.strip
    assert_includes node.text, "Miembro desde marzo de 2026"
    assert_not_includes node.text, "repositorio"
    assert_empty node.css("a")
    assert_empty node.css("#profile_bio, #profile_country")
  end

  test "lists country and bio after the member date" do
    user = users(:one)
    user.country = countries(:colombia)
    user.bio = "Poetical science"
    items = render_inline(Organisms::ProfileCard::Component.new(user: user, owner: false)).css("li")

    assert_equal 3, items.size
    assert_includes items[0].text, "Miembro desde"
    assert_equal "Colombia", items[1].text.strip
    assert_equal "Poetical science", items[2].text.strip
  end

  test "offers the edit link to the owner" do
    node = render_inline(Organisms::ProfileCard::Component.new(user: users(:one), owner: true))

    assert_equal "/profile/edit", node.css("a").first["href"]
  end
end
