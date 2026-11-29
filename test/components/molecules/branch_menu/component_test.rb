require "test_helper"

class Molecules::BranchMenu::ComponentTest < ViewComponent::TestCase
  Ref = Repositories::ListRefs::Ref

  setup do
    commit = Repository::Git::Commit.new("a" * 40, "Ada", "ada@example.com", 2.hours.ago, "Add the menu")
    @refs = [
      Ref.new("main", :branch, commit, 0, 0, true),
      Ref.new("feature", :branch, commit, 3, 1, false),
      Ref.new("v1", :tag, commit, 0, 0, false)
    ]
  end

  test "lists branches and tags with a preview, marking the current and default refs" do
    node = render_inline(Molecules::BranchMenu::Component.new(repository: repositories(:meelting), current: "feature", refs: @refs))

    assert_includes node.css("summary").text, "feature"
    options = node.css("[data-branch-menu-target='option']")
    assert_equal ["/ada/repositories/meelting", "/ada/repositories/meelting?ref=feature", "/ada/repositories/meelting?ref=v1"], options.map { |option_| option_["href"] }
    assert_equal "true", options[1]["aria-current"]
    assert options[2].key?("hidden")
    assert_includes options[0].text, "por defecto"
    assert_includes options[1].text, "↑3 ↓1"
    assert_equal %w[Ramas2 Etiquetas1], node.css("[role='tab']").map { |tab_| tab_.text.squish.delete(" ") }

    feature = node.at_css("[data-branch-menu-target='panel'][data-name='feature']")
    assert_includes feature.text, "Viendo ahora"
    assert_includes feature.text, "Add the menu"
    assert_includes feature.text, "por delante de main"
    assert_empty feature.css("a")
    assert_equal "/ada/repositories/meelting?ref=v1", node.at_css("[data-name='v1'][data-branch-menu-target='panel'] a")["href"]
    assert_empty node.css("form")
  end

  test "lets the owner create a branch from the current ref" do
    node = render_inline(Molecules::BranchMenu::Component.new(repository: repositories(:meelting), current: "v1", refs: @refs, owner: true))

    form = node.at_css("form#branch_create_form")
    assert_equal "/ada/repositories/meelting/branches", form["action"]
    assert_equal "v1", form.at_css("input[name='branch[from]']")["value"]
    assert_equal "tag", node.at_css("#branch_menu")["data-branch-menu-tab-value"]
    assert node.at_css("[data-branch-menu-target='createPanel']")
  end
end
