require "test_helper"

class Molecules::DraftCard::ComponentTest < ViewComponent::TestCase
  setup do
    I18n.locale = :es
    @user = users(:one)
    @draft = @user.tasks.create!(status: :created, title: "", wizard_step: "details",
      wizard_status: "to_do", repositories: [repositories(:meelting)])
  end

  teardown { I18n.locale = I18n.default_locale }

  test "links the title to the draft and falls back to the untitled label" do
    page = render_inline(Molecules::DraftCard::Component.new(draft: @draft, href: "/drafts/1"))

    assert_equal "Tarea sin título", page.at_css("h2 a").text.strip
    assert_equal "/drafts/1", page.at_css("h2 a")["href"]
  end

  test "shows the current step and the next step" do
    page = render_inline(Molecules::DraftCard::Component.new(draft: @draft, href: "/drafts/1"))

    assert_includes page.text, "Detalles"
    assert_includes page.text, "Siguiente paso Clasificación"
  end

  test "fills progress segments up to the current step" do
    page = render_inline(Molecules::DraftCard::Component.new(draft: @draft, href: "/drafts/1"))
    segments = page.css("span.h-1\\.5")

    assert_equal Task::WIZARD_STEPS.size, segments.size
    assert_equal 2, segments.count { |segment| segment["class"].include?("bg-lime") }
  end

  test "omits the next step on the last wizard step" do
    @draft.update!(wizard_step: "assignee")
    page = render_inline(Molecules::DraftCard::Component.new(draft: @draft, href: "/drafts/1"))

    assert_no_match(/Siguiente paso/, page.text)
  end
end
