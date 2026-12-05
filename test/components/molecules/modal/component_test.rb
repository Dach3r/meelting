require "test_helper"

class Molecules::Modal::ComponentTest < ViewComponent::TestCase
  test "defaults to the medium width" do
    dialog = render_inline(Molecules::Modal::Component.new(id: "dialog", title: "Title")) { "Body" }.css("dialog#dialog")

    assert_includes dialog.attr("class").value, "max-w-lg"
  end

  test "large size widens the dialog" do
    dialog = render_inline(Molecules::Modal::Component.new(id: "dialog", title: "Title", size: :lg)) { "Body" }.css("dialog#dialog")

    assert_includes dialog.attr("class").value, "max-w-2xl"
    refute_includes dialog.attr("class").value, "max-w-lg"
  end
end
