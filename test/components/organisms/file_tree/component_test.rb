require "test_helper"

class Organisms::FileTree::ComponentTest < ViewComponent::TestCase
  Node = Repositories::ListFileTree::Node

  test "links folders and files for the ref, indents by depth and marks the current path" do
    nodes = [
      Node.new(name: "app", path: "app", kind: :tree, depth: 0, open: true, current: false),
      Node.new(name: "user.rb", path: "app/user.rb", kind: :blob, depth: 1, open: false, current: true),
      Node.new(name: "lib", path: "lib", kind: :tree, depth: 0, open: false, current: false)
    ]
    node = render_inline(Organisms::FileTree::Component.new(repository: repositories(:meelting), ref: "dev", refs: [], nodes: nodes))

    assert_equal "/ada/repositories/meelting/tree/app?ref=dev", node.css("[data-node=app]").attr("href").value
    assert_equal "/ada/repositories/meelting/blob/app/user.rb?ref=dev", node.css("[data-node='app/user.rb']").attr("href").value
    assert_equal "padding-left: 24px", node.css("[data-node='app/user.rb']").attr("style").value
    assert_equal "app/user.rb", node.css("[aria-current=page]").attr("data-node").value
    assert_equal "Archivos", node.css("strong").text
    assert_equal "Ocultar árbol", node.css("[data-action='file-tree#toggle']").attr("aria-label").value
  end

  test "offers to show the tree when collapsed" do
    node = render_inline(Organisms::FileTree::Component.new(repository: repositories(:meelting), ref: "main", refs: [], nodes: [], collapsed: true))

    assert_equal "false", node.css("[data-action='file-tree#toggle']").attr("aria-expanded").value
    assert_equal "Mostrar árbol", node.css("[data-action='file-tree#toggle']").attr("aria-label").value
  end
end
