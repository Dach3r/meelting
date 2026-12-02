require "test_helper"

class Molecules::CloneMenu::ComponentTest < ViewComponent::TestCase
  test "shows the https url with an icon copy button" do
    node = render_inline(Molecules::CloneMenu::Component.new(repository: repositories(:meelting), git_token: access_tokens(:git)))

    assert_equal "Clone", node.css("summary").text.strip
    assert_equal "http://test.host/ada/meelting.git", node.css("code").text
    assert_equal "clipboard#copy", node.css("button").attr("data-action").value
    assert_equal "Copy URL", node.css("button [data-clipboard-target=label]").text
    assert_empty node.css("#clone_stats")
    assert_empty node.css("#clone_token_notice")
  end

  test "links archives of the current ref" do
    node = render_inline(Molecules::CloneMenu::Component.new(repository: repositories(:meelting), ref: "feature/x", git_token: access_tokens(:git)))

    assert_equal "/ada/repositories/meelting/archive/feature/x.zip", node.css("[data-archive=zip]").attr("href").value
    assert_equal "/ada/repositories/meelting/archive/feature/x.tar.gz", node.css("[data-archive='tar.gz']").attr("href").value
    assert_equal 2, node.css("#clone_actions a").size
  end

  test "asks to create a token when there is none" do
    node = render_inline(Molecules::CloneMenu::Component.new(repository: repositories(:meelting), owner: true))

    assert_equal "missing", node.css("#clone_token_notice").attr("data-state").value
    assert_equal "/access_tokens/new?back_url=%2Fada%2Frepositories%2Fmeelting%3Ftransport%3Dhttps", node.css("#clone_token_notice a").attr("href").value
  end

  test "warns when the git token expires soon" do
    token = access_tokens(:git)
    token.expires_at = 5.days.from_now

    node = render_inline(Molecules::CloneMenu::Component.new(repository: repositories(:meelting), git_token: token, owner: true))

    assert_equal "Your token “Laptop” expires in 5 days. Renew", node.css("#clone_token_notice p").text.squish
  end

  test "hides token hints from visitors" do
    node = render_inline(Molecules::CloneMenu::Component.new(repository: repositories(:public_notes)))

    assert_empty node.css("#clone_token_notice")
    assert_empty node.css("a[href^='/access_tokens']")
    assert_equal "http://test.host/alan/notes.git", node.css("code").text
  end

  test "offers SSH first alongside HTTPS and a remote update command" do
    config = Rails.configuration.x
    original = [config.ssh_host, config.ssh_port, config.ssh_user]
    config.ssh_host, config.ssh_port, config.ssh_user = "git.example.com", 2022, "rails"

    I18n.with_locale(:es) do
      node = render_inline(Molecules::CloneMenu::Component.new(repository: repositories(:meelting)))

      selector = node.at_css("[role=group]")
      assert_equal "Transporte de Git", selector["aria-label"]
      buttons = selector.css("button")
      assert_equal %w[ssh https], buttons.map { |button| button["data-transport"] }
      assert_equal %w[true false], buttons.map { |button| button["aria-pressed"] }
      copy_buttons = node.css("[data-transport=ssh] code.overflow-x-auto.whitespace-nowrap + button[data-action='clipboard#copy']")
      ssh_url = "ssh://rails@git.example.com:2022/ada/meelting.git"
      assert_equal [ssh_url, "git remote set-url origin #{ssh_url}"], copy_buttons.map { |button| button.previous_element.text }
      assert_equal "Claves SSH", node.at_css("a[href='/ssh_keys?back_url=%2Fada%2Frepositories%2Fmeelting%3Ftransport%3Dssh']").text
      assert_equal "http://test.host/ada/meelting.git", node.at_css("[data-transport=https][hidden] code").text
    end
  ensure
    config.ssh_host, config.ssh_port, config.ssh_user = original
  end
end
