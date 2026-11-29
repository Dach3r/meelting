require "test_helper"

class Repositories::ListCommitsTest < ActiveSupport::TestCase
  test "pages the commits that touched a path with their total" do
    with_git_root do
      repository = repositories(:meelting)
      create_bare_repository(repository, files: { "app/a.rb" => "0\n", "README.md" => "hi\n" })
      push_commit(repository, files: { "app/a.rb" => "1\n" }, message: "feat(app): one")
      push_commit(repository, files: { "app/a.rb" => "2\n" }, message: "feat(app): two")
      push_commit(repository, files: { "README.md" => "bye\n" }, message: "docs: readme")

      first = Repositories::ListCommits.call(repository, ref: "main", path: "app/a.rb", per_page: 2)
      second = Repositories::ListCommits.call(repository, ref: "main", path: "app/a.rb", page: 2, per_page: 2)

      assert_equal :blob, first.kind
      assert_equal 3, first.count
      assert_equal ["feat(app): two", "feat(app): one"], first.commits.map(&:subject)
      assert_equal "feat(app): two", first.last_commit.subject
      assert_equal 2, first.next_page
      assert_equal ["Initial commit"], second.commits.map(&:subject)
      assert_nil second.next_page
      assert_equal "Test", first.authors["test@example.com"]

      root = Repositories::ListCommits.call(repository, ref: "main")
      assert root.tree?
      assert_equal 4, root.count
    end
  end

  test "returns nil for a missing path or ref" do
    with_git_root do
      repository = repositories(:meelting)
      create_bare_repository(repository, files: { "README.md" => "hi\n" })

      assert_nil Repositories::ListCommits.call(repository, ref: "main", path: "nope")
      assert_nil Repositories::ListCommits.call(repository, ref: "nope")
    end
  end
end
