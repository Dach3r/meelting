require "test_helper"

class Molecules::BranchMenu::ComponentTest < ViewComponent::TestCase
  Ref = Repositories::ListRefs::Ref
  Activity = Repositories::ListRefs::Activity

  setup do
    commit = Repository::Git::Commit.new("a" * 40, "Ada Lovelace", "ada@example.com", 2.hours.ago, "Add the menu")
    recent = Repository::Git::Commit.new("c" * 40, "Ada Lovelace", "ada@example.com", 1.hour.ago, "Add the form")
    old = Repository::Git::Commit.new("b" * 40, "Grace Hopper", "grace@example.com", 2.months.ago, "Try webhooks")
    activity = Activity.new([0] * 28 + [1, 2], ["Ada Lovelace", "Grace Hopper"])
    @refs = [
      Ref.new("main", :branch, commit, 0, 0, true, [], activity),
      Ref.new("feature", :branch, recent, 5, 1, false, [commit, commit, commit], activity),
      Ref.new("spike", :branch, old, 0, 12, false, [], Activity.new([0] * 30, [])),
      Ref.new("v1", :tag, commit, 0, 0, false, [], nil)
    ]
  end

  test "lists the selected branch first, then the rest by latest commit, each with its age" do
    node = render_inline(Molecules::BranchMenu::Component.new(repository: repositories(:meelting), current: "spike", refs: @refs))

    assert_includes node.css("summary").text, "spike"
    options = node.css("[data-branch-menu-target='option']")
    assert_equal %w[spike feature main], options.map { |option_| option_["data-name"] }
    assert_equal %w[/ada/repositories/meelting/branches/spike /ada/repositories/meelting/branches/feature /ada/repositories/meelting/branches/main], options.map { |option_| option_["href"] }
    assert_equal "true", options[0]["aria-current"]
    assert_includes options[1].text, "1 h ago"
    assert_includes options[0].text, "2 mo ago"
    assert_includes options[2].text, "2 h ago"
    assert_nil options[2]["aria-current"]
    assert_equal "AL", options[1].at_css("[role=img]").text
    assert_empty node.css("[data-name='v1']")
    assert_empty node.css("[role='tab'], [data-branch-menu-target='panel'], [data-branch-menu-target='group']")
    assert_empty node.css("form")
  end

  test "lets the owner create a branch from the current ref" do
    node = render_inline(Molecules::BranchMenu::Component.new(repository: repositories(:meelting), current: "feature", refs: @refs, owner: true))

    form = node.at_css("form#branch_create_form")
    assert_equal "/ada/repositories/meelting/branches", form["action"]
    assert_equal "feature", form.at_css("input[name='branch[from]']")["value"]
    assert node.at_css("[data-branch-menu-target='createOption']")
  end
end
