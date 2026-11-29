require "test_helper"

class Molecules::CommitSubject::ComponentTest < ViewComponent::TestCase
  test "sets the type apart and preserves the gitmoji" do
    commit = Repository::Git::Commit.new(sha: "a" * 40, author_name: "Ada", author_email: "a@x.com", authored_at: Time.current, subject: "🐛 fix(raw): serve ranges")
    node = render_inline(Molecules::CommitSubject::Component.new(commit: commit, class: "truncate"))

    assert_equal "🐛 fix(raw): serve ranges", node.css("span.truncate").text
    assert_equal "fix(raw):", node.css("span.font-mono").text
  end

  test "renders a plain subject as is" do
    commit = Repository::Git::Commit.new(sha: "a" * 40, author_name: "Ada", author_email: "a@x.com", authored_at: Time.current, subject: "Initial commit")
    node = render_inline(Molecules::CommitSubject::Component.new(commit: commit))

    assert_equal "Initial commit", node.text
    assert_empty node.css("span.font-mono")
  end
end
