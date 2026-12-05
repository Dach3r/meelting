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

    assert_equal "/ada/repositories/meelting/tree/app?ref=dev", node.css("[data-node=app] a").attr("href").value
    assert_equal "/ada/repositories/meelting/blob/app/user.rb?ref=dev", node.css("[data-node='app/user.rb'] a").attr("href").value
    assert_equal "padding-left: 24px", node.css("[data-node='app/user.rb']").attr("style").value
    assert_equal "app/user.rb", node.css("[aria-current=page]").first.ancestors("[data-node]").attr("data-node").value
    assert_equal "Files", node.css("strong").text
    assert_equal "Filter files", node.css("header details:not([open]) > input[type=search]").attr("placeholder").value
    assert_equal "/ada/repositories/meelting/paths?ref=dev", node.at_css("#file_tree")["data-repository-file-filter-url-value"]
    assert_equal "/ada/repositories/meelting/blob/__path__?ref=dev", node.at_css("#file_tree")["data-repository-file-filter-file-url-value"]
    assert_empty node.css("dialog")
  end

  test "gives folders an arrow that opens and closes them, files none" do
    nodes = [
      Node.new(name: "app", path: "app", kind: :tree, depth: 0, open: true, current: false),
      Node.new(name: "lib", path: "lib", kind: :tree, depth: 0, open: false, current: false),
      Node.new(name: "README.md", path: "README.md", kind: :blob, depth: 0, open: false, current: false)
    ]
    node = render_inline(Organisms::FileTree::Component.new(repository: repositories(:meelting), ref: "dev", refs: [], nodes: nodes))

    assert_equal "true", node.css("[data-node=app] button").attr("aria-expanded").value
    assert_equal "false", node.css("[data-node=lib] button").attr("aria-expanded").value
    assert_equal "/ada/repositories/meelting/tree_nodes?dir=lib&ref=dev", node.css("[data-node=lib] button").attr("data-url").value
    assert_empty node.css("[data-node='README.md'] button")
  end

  test "links files to their editor when editing files" do
    nodes = [
      Node.new(name: "app", path: "app", kind: :tree, depth: 0, open: false, current: false),
      Node.new(name: "user.rb", path: "app/user.rb", kind: :blob, depth: 1, open: false, current: true)
    ]
    node = render_inline(Organisms::FileTree::Component.new(repository: repositories(:meelting), ref: "dev", refs: [], nodes: nodes, edit_files: true))

    assert_equal "/ada/repositories/meelting/edit/app/user.rb?ref=dev", node.css("[data-node='app/user.rb'] a").attr("href").value
    assert_equal "/ada/repositories/meelting/tree/app?ref=dev", node.css("[data-node=app] a").attr("href").value
    assert_equal "/ada/repositories/meelting/edit/__path__?ref=dev", node.at_css("#file_tree")["data-repository-file-filter-file-url-value"]
    assert_equal "/ada/repositories/meelting/tree_nodes?dir=app&edit_files=true&ref=dev", node.css("[data-node=app] button").attr("data-url").value
  end
end
