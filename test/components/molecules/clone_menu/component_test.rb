require "test_helper"

class Molecules::CloneMenu::ComponentTest < ViewComponent::TestCase
  test "shows the credential-free https url with a copy button" do
    node = render_inline(Molecules::CloneMenu::Component.new(repository: repositories(:meelting)))

    assert_equal "Clonar", node.css("summary").text.strip
    assert_equal "http://test.host/ada/meelting.git", node.css("code").text
    assert_equal "clipboard#copy", node.css("button").attr("data-action").value
  end
end
