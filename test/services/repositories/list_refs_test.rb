require "test_helper"

class Repositories::ListRefsTest < ActiveSupport::TestCase
  test "lists the default branch first, then branches and tags by recency, with divergence from the default" do
    with_git_root do
      repository = repositories(:meelting)
      create_bare_repository(repository, files: { "README.md" => "# Meelting\n" })
      git = repository.git
      person = Repository::Git::Identity.new(name: "Ada", email: "ada@example.com")
      ahead = git.commit_tree(git.mktree([]), message: "Ahead", author: person, committer: person, parents: [repository.head_sha])
      git.create_ref("refs/heads/feature", ahead)
      git.create_ref("refs/tags/v1", repository.head_sha)

      refs = Repositories::ListRefs.call(repository)

      assert_equal [["main", :branch, true], ["feature", :branch, false], ["v1", :tag, false]], refs.map { |ref_| [ref_.name, ref_.kind, ref_.default] }
      assert_equal [1, 0], [refs.second.ahead, refs.second.behind]
      assert refs.second.compared?
      assert_not refs.first.compared?
      assert_not refs.third.compared?
      assert_equal "Ahead", refs.second.commit.subject
      assert_equal ["Ahead"], refs.second.exclusive.map(&:subject)
      assert_empty refs.first.exclusive
      assert_equal 30, refs.second.activity.days.size
      assert_equal 2, refs.second.activity.days.last
      assert_includes refs.second.activity.authors, "Ada"
      assert_equal :week, refs.second.recency
      assert_nil refs.third.activity
    end
  end
end
