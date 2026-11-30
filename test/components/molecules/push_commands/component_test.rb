require "test_helper"

class Molecules::PushCommands::ComponentTest < ViewComponent::TestCase
  setup { @repository = repositories(:meelting) }

  test "lists the commands of a new project and of an existing one, one per row, without credentials" do
    node = render_inline(Molecules::PushCommands::Component.new(repository: @repository))
    remote = "git remote add origin http://test.host/ada/meelting.git"

    assert_equal [
      'echo "# meelting" >> README.md', "git init", "git add README.md", 'git commit -m "first commit"',
      "git branch -M main", remote, "git push -u origin main"
    ], node.css("[data-mode=new] li code").map(&:text)
    assert_equal [remote, "git branch -M main", "git push -u origin main"], node.css("[data-mode=existing] li code").map(&:text)
    assert_equal %w[01 02 03 04 05 06 07], node.css("[data-mode=new] li span").map(&:text)
    assert_equal "account access token", node.at_css('a[href="/access_tokens?back_url=%2Fada%2Frepositories%2Fmeelting%3Ftransport%3Dhttps"]').text
    assert_empty node.css("button[data-git-transport-target=tab]")
  end

  test "starts on the new project tab and switches panels with the push-guide controller" do
    node = render_inline(Molecules::PushCommands::Component.new(repository: @repository))

    assert_includes node.css("#push_commands").first["data-controller"].split, "push-guide"
    assert_equal %w[true false], node.css("button[data-push-guide-target=tab]").map { _1["aria-pressed"] }
    assert_equal ["New project", "I already have a project"], node.css("button[data-push-guide-target=tab]").map(&:text)
    assert_nil node.css("[data-push-guide-target=panel][data-mode=new]").first["hidden"]
    assert_not_nil node.css("[data-push-guide-target=panel][data-mode=existing]").first["hidden"]
    assert_equal ["Copy"] * 10, node.css("li button[data-clipboard-target=label]").map(&:text)
  end

  test "defaults to SSH and offers account tokens for HTTPS" do
    config = Rails.configuration.x
    original = [config.ssh_host, config.ssh_port]
    config.ssh_host, config.ssh_port = "git.example.com", 2222

    node = render_inline(Molecules::PushCommands::Component.new(repository: @repository))

    assert_equal %w[SSH HTTPS], node.css("button[data-git-transport-target=tab]").map(&:text)
    assert_equal %w[true false], node.css("button[data-git-transport-target=tab]").map { _1["aria-pressed"] }
    assert_equal "ssh://git@git.example.com:2222/ada/meelting.git", node.at_css("div[data-transport=ssh] code").text.strip
    assert_includes node.css("[data-transport=ssh]").map(&:text).join, "git remote add origin ssh://git@git.example.com:2222/ada/meelting.git"
    assert node.at_css("[data-transport=ssh] a[href='/ssh_keys?back_url=%2Fada%2Frepositories%2Fmeelting%3Ftransport%3Dssh']")
    assert node.at_css("[data-transport=https][hidden] a[href^='/access_tokens']")
    assert_includes node.css("div[data-transport=https]").map(&:text).join, "git_read and git_write"
  ensure
    config.ssh_host, config.ssh_port = original
  end
end
