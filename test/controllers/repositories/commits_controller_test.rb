require "test_helper"

class Repositories::CommitsControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:one) }

  test "lists the commits of a folder grouped by day with the tree opened on it" do
    with_git_root do
      repository = repositories(:meelting)
      create_bare_repository(repository, files: { "README.md" => "hi\n" })
      repository.git.create_ref("refs/heads/legacy", repository.head_sha)
      push_commit(repository, files: { "app/a.rb" => "0\n" }, message: "Add app")
      repository.git.create_ref("refs/heads/dev", repository.head_sha)
      push_commit(repository, files: { "app/a.rb" => "1\n" }, message: "✨ feat(app): change a")

      get repository_commits_path("ada", "meelting", "app")

      assert_response :success
      assert_select "#commits_header h1", "Historial"
      assert_select "#commits_header .nb-chip", "2 confirmaciones"
      assert_select "#commits_breadcrumb [aria-current=page]", "app"
      assert_select "#commits_header a[href=?]", repository_tree_path("ada", "meelting", "app")
      assert_select "#branch_menu a[href=?]", repository_commits_path("ada", "meelting", "app", ref: "dev")
      assert_select "#branch_menu a[href=?]", repository_commits_path("ada", "meelting", ref: "legacy")
      assert_select "[data-commit]", 2
      assert_select "[data-commit]:first-child", /feat\(app\):\s+change a/
      assert_select "[data-commit]", { text: /✨/, count: 1 }
      assert_select "#file_tree [data-node=app] a[aria-current=page]"
      assert_select "#commits_pagination", 0
    end
  end

  test "lists the whole branch at the root and not found for a missing path" do
    with_git_root do
      create_bare_repository(repositories(:meelting), files: { "README.md" => "hi\n" })

      get repository_commits_path("ada", "meelting")
      assert_response :success
      assert_select "#commits_breadcrumb", 0
      assert_select "[data-commit]", 1

      get repository_commits_path("ada", "meelting", "nope")
      assert_response :not_found
    end
  end

  test "opens an immutable snapshot from repository and file history" do
    with_git_root do
      repository = repositories(:meelting)
      create_bare_repository(repository, files: { "app/a.rb" => "old\n" })
      sha = repository.head_sha
      ref = "commit:#{sha}"
      push_commit(repository, files: { "app/a.rb" => "new\n" }, message: "Update file")

      root = repository_commit_snapshot_path("ada", "meelting", sha)
      tree = repository_commit_tree_path("ada", "meelting", sha, "app")
      blob = repository_commit_blob_path("ada", "meelting", sha, "app/a.rb")
      history = repository_commits_path("ada", "meelting")
      get history
      diff = repository_commit_diff_path("ada", "meelting", sha, back_url: history)
      assert_equal [diff, diff, root], css_select("[data-commit='#{sha}'] a").map { |link_| link_["href"] }

      assert_equal "/ada/repositories/meelting/commits/#{sha}", root
      get repository_path("ada", "meelting", ref: ref)
      assert_response :success
      assert_select "a[href=?]", tree

      get root
      assert_response :success
      assert_select "#branch_menu summary", /Confirmación #{sha.first(7)}/
      assert_select "a[href=?]", tree

      get tree
      assert_response :success
      assert_select "a[href=?]", blob

      get blob
      assert_response :success
      get repository_commit_raw_path("ada", "meelting", sha, "app/a.rb")
      assert_response :success
      assert_equal "old\n", response.body

      file_history = repository_commits_path("ada", "meelting", "app/a.rb")
      get file_history
      diff = repository_commit_diff_path("ada", "meelting", sha, back_url: file_history)
      assert_equal [diff, diff, blob], css_select("[data-commit='#{sha}'] a").map { |link_| link_["href"] }

      get repository_commit_paths_path("ada", "meelting", sha)
      assert_equal ["app/a.rb"], response.parsed_body

      get repository_commit_history_path("ada", "meelting", sha, "app/a.rb")
      assert_response :success
      assert_select "[data-commit]", 1
      assert_select "#commits_header a[href=?]", blob

      get repository_commit_archive_path("ada", "meelting", sha, "zip")
      assert_response :success
      assert_equal %("#{sha}.zip"), response.headers["ETag"]

      [sha.first(7), repository.git.hash_object("blob"), "0" * 40].each do |invalid|
        get "/ada/repositories/meelting/commits/#{invalid}"
        assert_response :not_found
      end
    end
  end

  test "scopes repositories to the current user" do
    get repository_commits_path("alan", "secret-notes")

    assert_response :not_found
  end
end
