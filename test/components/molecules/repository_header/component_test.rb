require "test_helper"

class Molecules::RepositoryHeader::ComponentTest < ViewComponent::TestCase
  test "renders identity and actions" do
    node = render_inline(Molecules::RepositoryHeader::Component.new(repository: repositories(:meelting)))

    assert_equal "Meelting", node.css("h1").text
    assert_equal "m", node.css("[aria-hidden=true]").first.text
    assert_includes node.text, "Privado"
    assert_equal "Asignar issue a un agente", node.css("button[disabled]").text.strip
    assert node.at_css("#clone_menu")
  end

  test "omits the description when absent" do
    repository = repositories(:meelting)
    repository.description = ""
    node = render_inline(Molecules::RepositoryHeader::Component.new(repository: repository))

    assert_empty node.css("h1 ~ p")
  end
end
