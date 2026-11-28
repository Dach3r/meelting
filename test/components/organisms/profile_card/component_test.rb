require "test_helper"

class Organisms::ProfileCard::ComponentTest < ViewComponent::TestCase
  test "shows the identity, counts and member date" do
    user = users(:one)
    user.created_at = Time.zone.local(2026, 3, 4)
    node = render_inline(Organisms::ProfileCard::Component.new(user: user, owner: false, counts: { "public" => 2 }))

    assert_equal "Ada Lovelace", node.css("h1").text
    assert_equal "AL", node.css("span[aria-hidden]").first.text.strip
    assert_includes node.text, "2 repositorios"
    assert_includes node.text, "Miembro desde marzo de 2026"
    assert_empty node.css("a")
    assert_empty node.css("#profile_bio, #profile_location")
  end

  test "offers the edit link and the public count to the owner" do
    node = render_inline(Organisms::ProfileCard::Component.new(user: users(:one), owner: true, counts: { "public" => 1, "private" => 2 }))

    assert_equal "/profile/edit", node.css("a").first["href"]
    assert_includes node.text, "3 repositorios"
    assert_includes node.text, "1 público"
  end
end
