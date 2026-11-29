require "test_helper"

class Atoms::CopyButton::ComponentTest < ViewComponent::TestCase
  test "copies the text with an accessible label" do
    node = render_inline(Atoms::CopyButton::Component.new(text: "app/x.rb", label: "Copiar ruta", copied: "Ruta copiada", id: "copy"))

    assert_equal "app/x.rb", node.css("#copy [data-clipboard-target=source]").text
    assert_equal "Ruta copiada", node.css("#copy").attr("data-clipboard-copied-value").value
    assert_equal "Copiar ruta", node.css("button").attr("title").value
  end
end
