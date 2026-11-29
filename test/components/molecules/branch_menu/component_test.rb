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

  test "lists branches and tags with a preview, marking the current and default refs" do
    node = render_inline(Molecules::BranchMenu::Component.new(repository: repositories(:meelting), current: "feature", refs: @refs))

    assert_includes node.css("summary").text, "feature"
    options = node.css("[data-branch-menu-target='option']")
    assert_equal %w[main feature spike v1].map { |name_| "/ada/repositories/meelting#{"?ref=#{name_}" unless name_ == "main"}" }, options.map { |option_| option_["href"] }
    assert_equal "true", options[1]["aria-current"]
    assert options[3].key?("hidden")
    assert_includes options[0].text, "por defecto"
    assert_equal "5 commits por delante y 1 por detrás de main", options[1].at_css("svg[role=img]")["aria-label"]
    assert_equal "GH", options[2].at_css("[role=img]").text
    assert_equal ["Esta semana", "Inactivas · más de 30 días"], node.css("[data-branch-menu-target='group']").map(&:text)
    assert_equal %w[Ramas3 Etiquetas1], node.css("[role='tab']").map { |tab_| tab_.text.squish.delete(" ") }

    main = node.at_css("[data-branch-menu-target='panel'][data-name='main']")
    assert_includes main.text, "2 autores este mes"
    assert_includes main.text, "Add the menu"

    feature = node.at_css("[data-branch-menu-target='panel'][data-name='feature']")
    assert_equal ["Viendo ahora", "↑ 5", "↓ 1 de main"], feature.css("span.rounded-md").map(&:text)
    assert_includes feature.text, "Commits, últimos 30 días"
    assert_includes feature.text, "Solo en esta rama"
    assert_equal 3, feature.css("li [role=img]").size
    assert_includes feature.text, "y 2 más"
    assert_empty feature.css("a")

    spike = node.at_css("[data-branch-menu-target='panel'][data-name='spike']")
    assert_equal ["Inactiva", "↑ 0", "↓ 12 de main"], spike.css("span.rounded-md").map(&:text)
    assert_includes spike.text, "Todo su trabajo ya está en main."
    assert_equal "Cambiar", spike.at_css("a").text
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
