require "test_helper"

class Molecules::ReadmeCard::ComponentTest < ViewComponent::TestCase
  test "renders the readme text escaped" do
    readme = Repositories::ListTree::Readme.new(name: "README.md", text: "# Hi <script>\n")
    node = render_inline(Molecules::ReadmeCard::Component.new(readme: readme))

    assert_equal "README", node.css("h2").text
    assert_includes node.to_html, "# Hi &lt;script&gt;"
  end
end
