require "test_helper"

class Molecules::PushCommands::ComponentTest < ViewComponent::TestCase
  setup { @repository = repositories(:meelting) }

  test "lists the commands of a new project and of an existing one, one per row, without credentials" do
    node = render_inline(Molecules::PushCommands::Component.new(repository: @repository))
    remote = "git remote add origin http://test.host/ada/meelting.git"

    assert_equal [
      'echo "# meelting" >> README.md', "git init", "git add README.md", 'git commit -m "primer commit"',
      "git branch -M main", remote, "git push -u origin main"
    ], node.css("[data-mode=new] li code").map(&:text)
    assert_equal [remote, "git branch -M main", "git push -u origin main"], node.css("[data-mode=existing] li code").map(&:text)
    assert_equal %w[01 02 03 04 05 06 07], node.css("[data-mode=new] li span").map(&:text)
    assert_equal "/ada/repositories/meelting/push_token", node.css("form").first["action"]
    assert_includes node.css("form button").text, "Generar token"
    assert_empty node.css("#push_token")
  end

  test "starts on the new project tab and switches panels with the push-guide controller" do
    node = render_inline(Molecules::PushCommands::Component.new(repository: @repository))

    assert_equal "push-guide", node.css("#push_commands").first["data-controller"]
    assert_equal %w[true false], node.css("button[data-push-guide-target=tab]").map { _1["aria-pressed"] }
    assert_equal ["Proyecto nuevo", "Ya tengo un proyecto"], node.css("button[data-push-guide-target=tab]").map(&:text)
    assert_nil node.css("[data-push-guide-target=panel][data-mode=new]").first["hidden"]
    assert_not_nil node.css("[data-push-guide-target=panel][data-mode=existing]").first["hidden"]
    assert_equal ["Copiar"] * 10, node.css("li button[data-clipboard-target=label]").map(&:text)
  end

  test "opens the token in a modal apart from the commands, as the password for the username" do
    token = users(:one).access_tokens.create!(name: "push", scopes: %w[git_read git_write])
    node = render_inline(Molecules::PushCommands::Component.new(repository: @repository, access_token: token))

    assert_not_includes node.css("li code").text, token.plain_token
    remote_url = node.css("li code").text[%r{git remote add origin (\S+)}, 1]
    assert_nil URI.parse(remote_url).userinfo
    assert_equal ["ada", token.plain_token], node.css("#push_token code").map(&:text)
    assert_includes node.css("#push_token").text, "credential helper"
    assert_equal "dialog", node.css("dialog#push_token").first["data-controller"]
    assert_equal 2, node.css("form").size
    assert_equal %w[git_read git_write], node.css("#push_token input[type=checkbox][checked]").map { _1["value"] }
    assert_equal 3, node.css("#push_token input[type=checkbox]").size
    assert_equal "/access_tokens/#{token.id}", node.css("#push_token form").first["action"]
    assert_equal "Aceptar", node.css("#push_token form button[type=submit]").text
  end
end
