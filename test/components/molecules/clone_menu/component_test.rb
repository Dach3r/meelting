require "test_helper"

class Molecules::CloneMenu::ComponentTest < ViewComponent::TestCase
  test "shows the https url with an icon copy button and repository stats" do
    node = render_inline(Molecules::CloneMenu::Component.new(repository: repositories(:meelting), size: 19_500_000, branches_count: 3, git_token: access_tokens(:git)))

    assert_equal "Clonar", node.css("summary").text.strip
    assert_equal "http://test.host/ada/meelting.git", node.css("code").text
    assert_equal "clipboard#copy", node.css("button").attr("data-action").value
    assert_equal "Copiar URL", node.css("button [data-clipboard-target=label]").text
    assert_equal ["18,6 MB", "3", "main"], node.css("#clone_stats dd").map(&:text)
    assert_equal ["tamaño", "ramas", "rama por defecto"], node.css("#clone_stats dt").map(&:text)
    assert_empty node.css("#clone_token_notice")
  end

  test "links archives of the current ref" do
    node = render_inline(Molecules::CloneMenu::Component.new(repository: repositories(:meelting), ref: "feature/x", git_token: access_tokens(:git)))

    assert_equal "/ada/repositories/meelting/archive/feature/x.zip", node.css("[data-archive=zip]").attr("href").value
    assert_equal "/ada/repositories/meelting/archive/feature/x.tar.gz", node.css("[data-archive='tar.gz']").attr("href").value
    assert_equal 2, node.css("#clone_actions a").size
    assert_equal ["main"], node.css("#clone_stats dd").map(&:text)
  end

  test "asks to create a token when there is none" do
    node = render_inline(Molecules::CloneMenu::Component.new(repository: repositories(:meelting), owner: true))

    assert_equal "missing", node.css("#clone_token_notice").attr("data-state").value
    assert_equal "/access_tokens/new", node.css("#clone_token_notice a").attr("href").value
  end

  test "warns when the git token expires soon" do
    token = access_tokens(:git)
    token.expires_at = 5.days.from_now

    node = render_inline(Molecules::CloneMenu::Component.new(repository: repositories(:meelting), git_token: token, owner: true))

    assert_equal "Tu token «Laptop» expira en 5 días. Renovar", node.css("#clone_token_notice p").text.squish
  end

  test "hides token hints from visitors" do
    node = render_inline(Molecules::CloneMenu::Component.new(repository: repositories(:public_notes)))

    assert_empty node.css("#clone_token_notice")
    assert_empty node.css("a[href='/access_tokens']")
    assert_equal "http://test.host/alan/notes.git", node.css("code").text
  end
end
