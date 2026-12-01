require "test_helper"

class Repositories::CommitDiffsControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:one) }

  test "reverts an external merge from its diff on the selected branch" do
    with_git_root do
      repository = repositories(:meelting)
      repository.update!(visibility: :public)
      create_bare_repository(repository, files: { "README.md" => "Old docs\n" })
      git = repository.git
      initial = repository.head_sha
      git.create_ref("refs/heads/feature", initial)
      push_commit(repository, branch: "feature", files: { "README.md" => "New docs\n" }, message: "Update docs")
      source = git.branch_commit("feature")
      identity = Repository::Git::Identity.new(name: "Test", email: "test@example.com")
      merge = git.commit_tree(git.commit_tree_sha(source), message: "Merge feature", author: identity,
        committer: identity, parents: [initial, source])
      git.create_ref("refs/heads/release", merge)

      path = repository_commit_revert_path("ada", "meelting", merge)
      diff = repository_commit_diff_path("ada", "meelting", merge)
      get diff
      assert_select "dialog form[action=?] select[name=branch] option", path, count: 1
      assert_select "option[value=release][selected]", text: "release"

      sign_in_as users(:two)
      post path, params: { branch: "release" }
      assert_response :not_found
      assert_equal merge, git.branch_commit("release")
      sign_in_as users(:one)
      post path, params: { branch: repository.default_branch }
      assert_equal I18n.t("pull_requests.revert_results.unavailable", locale: :es), flash[:alert]
      assert_equal initial, repository.head_sha

      post path, params: { branch: "release" }
      assert_redirected_to diff
      assert_equal I18n.t("pull_requests.revert_results.reverted", locale: :es), flash[:notice]
      revert = git.branch_commit("release")
      assert_equal [merge], git.commit_parents(revert)
      assert_equal "Old docs\n", git.blob_at(revert, "README.md")
      follow_redirect!
      assert_select "a", text: "Ver revert #{revert.first(7)}"
    end
  end

  test "links to the diff and shows the changes made by the selected commit" do
    with_git_root do
      repository = repositories(:meelting)
      create_bare_repository(repository, files: { "app/a.rb" => "puts :old\n", "README.md" => "# Project\n" })
      first = repository.head_sha
      push_commit(repository, files: { "app/a.rb" => 'return "<script>new</script>"' + "\n" }, message: "Update file")
      sha = repository.head_sha
      snapshot_path = repository_commit_snapshot_path("ada", "meelting", sha)
      root_path = repository_path("ada", "meelting")
      get root_path
      root_diff_path = repository_commit_diff_path("ada", "meelting", sha, back_url: root_path)
      assert_select "#last_commit a[href=?]", root_diff_path, /Update file/
      assert_select "[data-entry='app'] a[href=?]", root_diff_path, /Update file/
      assert_select "[data-entry='README.md'] a[href=?]", repository_commit_diff_path("ada", "meelting", first, back_url: root_path), /Initial commit/

      anchor = Digest::SHA256.hexdigest("app/a.rb")

      get snapshot_path
      snapshot_diff_path = repository_commit_diff_path("ada", "meelting", sha, back_url: snapshot_path)
      assert_select "a[href=?]", snapshot_diff_path
      get snapshot_diff_path
      assert_response :success
      assert_select "#diff_header a[href=?][aria-label]", snapshot_path
      assert_select "#diff_header a[href=?]", snapshot_path
      assert_select "#diff_header #copy_sha [data-clipboard-target=source]", sha
      assert_select "aside > header > details:not([open]) > input[type=search][data-action='input->diff-files#filter']"
      assert_select "nav li[data-diff-files-target=folder] details[open]" do
        assert_select "summary", "app"
        assert_select "a[href='##{anchor}'][title='app/a.rb']", "a.rb"
      end
      assert_select "[id='#{anchor}'] header details[open] > summary[aria-controls=#{anchor}-content]", "app/a.rb"
      assert_select "[id='#{anchor}'] header", /\+1.*−1/m
      assert_select "[id='#{anchor}'] a[href$='##{anchor}']"
      assert_select "[data-diff-line=deletion] [data-line-before]", "1"
      assert_select "[data-diff-line=addition] [data-line-after]", "1"
      assert_select "pre code", /-puts :old/
      assert_select "pre code", /\+return "<script>new<\/script>"/
      assert_select "[data-diff-line=addition] code span.k", "return"
      assert_select "pre script", count: 0

      get repository_commit_diff_path("ada", "meelting", first)
      assert_response :success
      assert_select "pre code", /\+puts :old/
    end
  end

  test "loads the selected file, more context, a Markdown preview and a copyable question" do
    with_git_root do
      repository = repositories(:meelting)
      original = (1..30).map { |number| "Original line #{number}" }
      create_bare_repository(repository, files: { "README.md" => original.join("\n") + "\n" })
      updated = original.dup
      updated[14] = "# Updated heading"
      push_commit(repository, files: { "README.md" => updated.join("\n") + "\n" }, message: "Update documentation")
      sha = repository.head_sha
      diff_path = repository_commit_diff_path("ada", "meelting", sha)

      get diff_path
      assert_response :success
      assert_select "pre code", { text: /Original line 1\z/, count: 0 }

      history_path = repository_commits_path("ada", "meelting", page: 2)
      get diff_path, params: { file: 0, mode: "context", back_url: history_path }
      assert_response :success
      assert_select "pre code", /Original line 1\z/
      assert_select "#diff_header a[href=?][aria-label]", history_path
      assert_select "a[href=?]", repository_commit_diff_path("ada", "meelting", sha, anchor: Digest::SHA256.hexdigest("README.md"), back_url: history_path)

      get diff_path, params: { file: 0, mode: "preview" }
      assert_response :success
      assert_select ".markdown-body h1", "Updated heading"
      assert_select "[data-diff-line]", count: 0

      get diff_path, params: { file: 0, mode: "view" }
      assert_redirected_to repository_commit_blob_path("ada", "meelting", sha, "README.md")

      get diff_path, params: { file: 0, mode: "ask" }
      assert_response :success
      assert_select "textarea[readonly]", /README.md.*\+\# Updated heading/m

      get diff_path, params: { file: 99, mode: "view" }
      assert_response :not_found
    end
  end

  test "handles an empty commit and rejects an unknown commit" do
    with_git_root do
      repository = repositories(:meelting)
      create_bare_repository(repository)

      get repository_commit_diff_path("ada", "meelting", repository.head_sha)
      assert_response :success
      assert_select "pre", count: 0

      get repository_commit_diff_path("ada", "meelting", repository.head_sha), params: { back_url: "/\\example.com" }
      assert_select "#diff_header a[href=?][aria-label]", repository_commits_path("ada", "meelting")

      get repository_commit_diff_path("ada", "meelting", "0" * 40)
      assert_response :not_found
    end
  end

  test "respects repository visibility" do
    with_git_root do
      repository = repositories(:secret_notes)
      create_bare_repository(repository, files: { "secret.txt" => "private content" })

      get repository_commit_diff_path(repository.user.username, repository.slug, repository.head_sha)
      assert_response :not_found
    end
  end
end
