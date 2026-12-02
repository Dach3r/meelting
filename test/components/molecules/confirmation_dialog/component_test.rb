require "test_helper"

class Molecules::ConfirmationDialog::ComponentTest < ViewComponent::TestCase
  def render_dialog(**options)
    render_inline(Molecules::ConfirmationDialog::Component.new(
      id: "dlg", title: "Delete item", message: "Remove it?", trigger_label: "Delete",
      confirm_label: "Confirm", url: "/items/1", method: :delete, **options
    ))
  end

  test "renders title, message and both actions" do
    dialog = render_dialog

    assert_equal "Delete item", dialog.css("dialog h2").text
    assert_equal "Remove it?", dialog.css("#dlg_message").text
    assert_equal "Confirm", dialog.css("button[type=submit]").text.strip
    assert_equal "dlg_title", dialog.css("dialog h2").first["id"]
  end

  test "uses the danger tone when destructive" do
    dialog = render_dialog(destructive: true)

    assert_selector_class dialog, "text-danger"
  end

  test "applies the given tone and icon" do
    dialog = render_dialog(tone: :success, icon: :archive)

    assert_selector_class dialog, "text-lime-deep"
    assert_not_empty dialog.css(".size-16 svg rect")
  end

  test "uses the accent color and information icon for informational confirmation" do
    dialog = render_dialog(tone: :info)

    assert_not_empty dialog.css(".size-16 svg circle")
    assert_selector_class dialog, "text-lime-deep"
    assert_includes dialog.css("button[type=submit]").first["class"].split, "dark:text-lime"
  end

  private

  def assert_selector_class(dialog, klass)
    assert_not_empty dialog.css("dialog .relative.grid.size-16.#{klass}")
  end
end
