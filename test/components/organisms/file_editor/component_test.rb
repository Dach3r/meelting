require "test_helper"

class Organisms::FileEditor::ComponentTest < ViewComponent::TestCase
  def render_editor(**form)
    render_inline(Organisms::FileEditor::Component.new(repository: repositories(:meelting), branch: "main",
      form: { path: "README.md", content: "# Hi\n", base_commit: "a" * 40, original_path: "README.md", **form }))
  end

  test "offers a preview tab for Markdown only" do
    assert_equal 1, render_editor.css("#file_edit_show_preview").size
    assert_equal 0, render_editor(path: "app.rb", original_path: "app.rb").css("#file_edit_show_preview").size
  end

  test "lays the highlighted source behind the editable text" do
    node = render_editor

    assert_equal 1, node.css("[data-file-editor-target='highlight']").size
    assert_match %r{/edit_highlight\?ref=main\z}, node.css("#file_editor")[0]["data-file-editor-highlight-url-value"]
  end

  test "suggests the default summary and a new branch name" do
    node = render_editor

    assert_equal "Update README.md", node.css("#file_edit_summary")[0]["value"]
    assert_match(/\Apatch-[0-9a-f]{6}\z/, node.css("#file_edit_new_branch")[0]["value"])
  end

  test "shows the error and the upstream change for a conflict" do
    lines = [Repository::Diff::Line.new(:hunk, nil, nil, "@@ -1 +1 @@"), Repository::Diff::Line.new(:deletion, 1, nil, "-old"),
             Repository::Diff::Line.new(:addition, nil, 1, "+new")]
    diff = Struct.new(:files).new([Repository::Diff::FileChange.new(path: "README.md", previous_path: nil, added: 1, removed: 1, lines: lines)])

    node = render_editor(error: :conflict, conflict_diff: diff)

    assert_equal 1, node.css("#file_edit_error").size
    assert_includes node.css("#file_edit_conflict").text, "+new"
  end
end
