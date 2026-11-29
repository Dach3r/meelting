require "test_helper"

class Molecules::BranchMenu::ComponentTest < ViewComponent::TestCase
  Ref = Repositories::ListRefs::Ref
  Activity = Repositories::ListRefs::Activity

  setup do
    commit = Repository::Git::Commit.new("a" * 40, "Ada Lovelace", "ada@example.com", 2.hours.ago, "Add the menu")
    old = Repository::Git::Commit.new("b" * 40, "Grace Hopper", "grace@example.com", 2.months.ago, "Try webhooks")
    activity = Activity.new([0] * 28 + [1, 2], ["Ada Lovelace", "Grace Hopper"])
    @refs = [
      Ref.new("main", :branch, commit, 0, 0, true, [], activity),
      Ref.new("feature", :branch, commit, 5, 1, false, [commit, commit, commit], activity),
      Ref.new("spike", :branch, old, 0, 12, false, [], Activity.new([0] * 30, [])),
      Ref.new("v1", :tag, commit, 0, 0, false, [], nil)
    ]
  end

  test "lists branches with a preview, marking the current and default refs" do
    node = render_inline(Molecules::BranchMenu::Component.new(repository: repositories(:meelting), current: "feature", refs: @refs))

    assert_includes node.css("summary").text, "feature"
    options = node.css("[data-branch-menu-target='option']")
    assert_equal %w[main feature spike].map { |name_| "/ada/repositories/meelting#{"?ref=#{name_}" unless name_ == "main"}" }, options.map { |option_| option_["href"] }
    assert_equal "true", options[1]["aria-current"]
    assert_includes options[0].text, "default"
    assert_equal "5 commits ahead of and 1 behind main", options[1].at_css("svg[role=img]")["aria-label"]
    assert_equal "GH", options[2].at_css("[role=img]").text
    assert_equal ["This week", "Inactive · over 30 days"], node.css("[data-branch-menu-target='group']").map(&:text)
    assert_empty node.css("[role='tab']")
    assert_empty node.css("[data-name='v1']")

    main = node.at_css("[data-branch-menu-target='panel'][data-name='main']")
    assert_includes main.text, "2 authors this month"
    assert_includes main.text, "Add the menu"

    feature = node.at_css("[data-branch-menu-target='panel'][data-name='feature']")
    assert_equal ["Viewing now", "↑ 5", "↓ 1 vs main"], feature.css("span.rounded-md").map(&:text)
    assert_includes feature.text, "Commits, last 30 days"
    assert_includes feature.text, "Only on this branch"
    assert_equal 3, feature.css("li [role=img]").size
    assert_includes feature.text, "and 2 more"
    assert_empty feature.css("a")

    spike = node.at_css("[data-branch-menu-target='panel'][data-name='spike']")
    assert_equal ["Inactive", "↑ 0", "↓ 12 vs main"], spike.css("span.rounded-md").map(&:text)
    assert_includes spike.text, "All its work is already in main."
    assert_equal "Switch", spike.at_css("a").text
    assert_empty node.css("form")
  end

  test "lets the owner create a branch from the current ref" do
    node = render_inline(Molecules::BranchMenu::Component.new(repository: repositories(:meelting), current: "feature", refs: @refs, owner: true))

    form = node.at_css("form#branch_create_form")
    assert_equal "/ada/repositories/meelting/branches", form["action"]
    assert_equal "feature", form.at_css("input[name='branch[from]']")["value"]
    assert node.at_css("[data-branch-menu-target='createPanel']")
  end
end
