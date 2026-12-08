require "test_helper"

class Molecules::MarkdownComposer::ComponentTest < ViewComponent::TestCase
  def builder
    ActionView::Helpers::FormBuilder.new(:task_comment, TaskComment.new, vc_test_controller.view_context, {})
  end

  def render_composer(**options)
    render_inline(Molecules::MarkdownComposer::Component.new(
      form: builder, attribute: :body, preview_url: "/comments/preview", label: "Add a comment", submit_label: "Comment", **options
    ))
  end

  test "renders a textarea with the requested number of rows" do
    composer = render_composer(rows: 6, maxlength: 100)

    textarea = composer.css("textarea[name='task_comment[body]']").sole
    assert_equal "6", textarea.attr("rows")
    assert_equal "100", textarea.attr("maxlength")
    assert_equal "Add a comment", textarea.attr("aria-label")
  end

  test "wires the preview url and the write and preview tabs to the controller" do
    composer = render_composer

    root = composer.css("[data-controller='markdown-composer']").sole
    assert_equal "/comments/preview", root.attr("data-markdown-composer-preview-url-value")
    assert_equal "markdown-composer#showWrite", composer.css("button[data-action='markdown-composer#showWrite']").sole.attr("data-action")
    assert_equal "markdown-composer#showPreview", composer.css("button[data-action='markdown-composer#showPreview']").sole.attr("data-action")
  end

  test "renders formatting tools unless the toolbar is disabled" do
    assert_equal 6, render_composer.css("[role='toolbar'] button").size
    assert_empty render_composer(toolbar: false).css("[role='toolbar']")
  end

  test "renders the submit button with its label" do
    composer = render_composer

    assert_equal "Comment", composer.css("input[type='submit']").sole.attr("value")
    assert_includes composer.text, "Markdown is supported"
  end

  test "merges classes into the root" do
    composer = render_composer(class: "sticky bottom-0", id: "composer")

    root = composer.css("div#composer").sole
    assert_includes root.attr("class"), "sticky bottom-0"
  end
end
