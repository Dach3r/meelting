require "test_helper"

class Molecules::CommitBar::ComponentTest < ViewComponent::TestCase
  test "shows the author, subject, sha, age and links the history" do
    commit = Repository::Git::Commit.new(sha: "b" * 40, author_name: "Ada L", author_email: "ada@example.com", authored_at: 2.hours.ago, subject: "✨ feat(repositories): show files")
    node = render_inline(Molecules::CommitBar::Component.new(commit: commit, author: "ada", count: 5, history_path: "/history", diff_path: "/diff", variant: :card))

    assert_includes node.css("#last_commit").text, "bbbbbbb"
    assert_includes node.css("#last_commit time").text, "ago"
    assert_equal "feat(repositories):", node.css("#last_commit .font-mono.text-forest-muted").first.text
    assert_equal 2, node.css("a[href='/diff']").size
    assert_equal "5 commits", node.css("a[href='/history']").text.strip
    assert_includes node.css("#last_commit").attr("class").value, "rounded-[14px]"
  end
end
