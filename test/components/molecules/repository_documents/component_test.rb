require "test_helper"

class Molecules::RepositoryDocuments::ComponentTest < ViewComponent::TestCase
  test "renders plain readme text escaped" do
    readme = Repositories::ListTree::Document.new(kind: :readme, spdx_id: nil, name: "README", text: "# Hi <script>\n", html: nil)
    node = render_inline(Molecules::RepositoryDocuments::Component.new(documents: [readme]))

    assert_equal "README", node.css("h2").text
    assert_includes node.to_html, "# Hi &lt;script&gt;"
  end

  test "renders markdown html when present" do
    readme = Repositories::ListTree::Document.new(kind: :readme, spdx_id: nil, name: "README.md", text: "# Hi\n", html: "<h1>Hi</h1>".html_safe)
    node = render_inline(Molecules::RepositoryDocuments::Component.new(documents: [readme]))

    assert_equal "Hi", node.css(".markdown-body h1").text
  end
end
