require "test_helper"

class Organisms::FileTable::ComponentTest < ViewComponent::TestCase
  test "renders the last commit bar and one row per entry with links for the ref" do
    commit = Repository::Git::Commit.new(sha: "a" * 40, author_name: "Ada L", author_email: "ada@example.com", authored_at: 4.minutes.ago, subject: "feat: things")
    entries = [
      Repositories::ListTree::Entry.new(name: ".project", path: ".project", kind: :tree, commit: commit),
      Repositories::ListTree::Entry.new(name: "README.md", path: "README.md", kind: :blob, commit: commit)
    ]
    tree = Repositories::ListTree::Result.new(ref: "feature", sha: "a" * 40, path: "", entries: entries, last_commit: commit, commit_count: 202, documents: [], authors: { "ada@example.com" => "ada" })
    node = render_inline(Organisms::FileTable::Component.new(repository: repositories(:meelting), tree: tree))

    assert_includes node.css("#last_commit").text, "ada"
    assert_includes node.css("#last_commit").text, "aaaaaaa"
    assert_includes node.css("#last_commit").text, "202 commits"
    assert_includes node.css("#last_commit").text, "4 minutes ago"
    assert_equal "/ada/repositories/meelting/tree/.project?ref=feature", node.css("[data-entry='.project'] a").attr("href").value
    assert_equal "/ada/repositories/meelting/blob/README.md?ref=feature", node.css("[data-entry='README.md'] a").attr("href").value
    assert_equal ".project", node.css(".text-lime-deep").text
    assert_empty node.css("a[aria-label]")
  end
end
