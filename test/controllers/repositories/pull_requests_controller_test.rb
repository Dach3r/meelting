require "test_helper"

class Repositories::PullRequestsControllerTest < ActionDispatch::IntegrationTest
  test "opens a pull request with the source changes and accepts a general comment" do
    with_branches do |repository|
      sign_in_as users(:one)

      get new_repository_pull_request_path("ada", "meelting")
      assert_response :success
      assert_select "select[name='pull_request[target_branch]'] option[selected][value=main]"
      assert_select "select[name='pull_request[source_branch]'] option[value='feature/docs']"

      assert_difference "repository.pull_requests.count", 1 do
        post repository_pull_requests_path("ada", "meelting"), params: { pull_request: attributes }
      end
      assert_response :see_other
      pull_request = repository.pull_requests.sole
      follow_redirect!
      assert_select "h1", "Update docs"
      assert_select "[data-diff-line=addition] code", "+New docs"
      assert_select "[data-diff-line=addition] code", { text: "+Target-only change", count: 0 }

      post repository_pull_request_comments_path("ada", "meelting", pull_request),
        params: { pull_request_comment: { body: "Ready for review" } }
      assert_response :see_other
      follow_redirect!
      assert_select "#comments article p", "Ready for review"

      get repository_pull_requests_path("ada", "meelting")
      assert_select "a[aria-current=page][href=?]", repository_pull_requests_path("ada", "meelting")
      assert_select "a[href=?]", repository_pull_request_path("ada", "meelting", pull_request), "Update docs"
    end
  end

  test "shows an empty state with the new pull request action to the owner" do
    with_branches do
      sign_in_as users(:one)

      get repository_pull_requests_path("ada", "meelting")
      assert_select "#no_pull_requests a[href=?]", new_repository_pull_request_path("ada", "meelting")
    end
  end

  test "shows an empty state without actions to other users" do
    with_branches do |repository|
      repository.update!(visibility: :public)
      sign_in_as users(:two)

      get repository_pull_requests_path("ada", "meelting")
      assert_select "#no_pull_requests"
      assert_select "#no_pull_requests a", count: 0
    end
  end

  test "rejects identical branches, missing branches and revision expressions" do
    with_branches do |repository|
      sign_in_as users(:one)

      assert_no_difference "repository.pull_requests.count" do
        %w[main missing feature/docs~0].each do |branch|
          post repository_pull_requests_path("ada", "meelting"), params: { pull_request: attributes.merge(source_branch: branch) }
          assert_response :unprocessable_entity
        end
      end
    end
  end

  test "keeps a private pull request scoped to its repository and owner" do
    with_branches do |repository|
      pull_request = repository.pull_requests.create!(attributes.merge(user: users(:one)))
      sign_in_as users(:two)

      get repository_pull_request_path("ada", "meelting", pull_request)
      assert_response :not_found

      assert_no_difference "PullRequestComment.count" do
        post repository_pull_request_comments_path("ada", "meelting", pull_request),
          params: { pull_request_comment: { body: "Comment" } }
        assert_response :not_found
      end
    end
  end

  test "merges the reviewed branches once and preserves the diff after deleting the source branch" do
    with_branches do |repository|
      pull_request = repository.pull_requests.create!(attributes.merge(user: users(:one)))
      sign_in_as users(:one)
      review = { source: repository.commit_for("feature/docs"), target: repository.head_sha }
      path = repository_pull_request_merge_path("ada", "meelting", pull_request)
      get repository_pull_request_path("ada", "meelting", pull_request)
      assert_select "form[action=?] input[name='merge[source]'][value=?]", path, review[:source]
      assert_select "form[action=?] input[name='merge[target]'][value=?]", path, review[:target]

      post path, params: { merge: review }
      assert_response :see_other
      assert_equal I18n.t("pull_requests.merge_results.merged", locale: :es), flash[:notice]
      merged = repository.head_sha
      assert_equal [review[:target], review[:source]], repository.git.commit_parents(merged)
      assert_equal "New docs\n", repository.git.blob_at(merged, "README.md")
      assert_equal "Target-only change\n", repository.git.blob_at(merged, "notes.txt")
      assert_equal merged, repository.git.pull_request_merge_commit(pull_request.id)

      post path, params: { merge: review }
      assert_equal I18n.t("pull_requests.merge_results.already_merged", locale: :es), flash[:alert]
      assert_equal merged, repository.head_sha

      assert system("git", "--git-dir=#{repository.git_path}", "update-ref", "-d", "refs/heads/feature/docs")
      follow_redirect!
      assert_select "a[href=?]", repository_commit_diff_path("ada", "meelting", merged)
      assert_select "[data-diff-line=addition] code", "+New docs"
      assert_select "form[action=?]", path, count: 0
    end
  end

  test "requires another review after a push and leaves conflicting branches intact" do
    with_branches do |repository|
      pull_request = repository.pull_requests.create!(attributes.merge(user: users(:one)))
      sign_in_as users(:one)
      source = repository.commit_for("feature/docs")
      reviewed_target = repository.head_sha
      push_commit(repository, files: { "README.md" => "Conflicting docs\n" }, message: "Change docs on main")
      target = repository.head_sha
      path = repository_pull_request_merge_path("ada", "meelting", pull_request)

      post path, params: { merge: { source: source, target: reviewed_target } }
      assert_equal I18n.t("pull_requests.merge_results.stale", locale: :es), flash[:alert]
      assert_equal target, repository.head_sha

      post path, params: { merge: { source: source, target: target } }
      assert_equal I18n.t("pull_requests.merge_results.conflict", locale: :es), flash[:alert]
      assert_equal target, repository.head_sha
      assert_nil repository.git.pull_request_merge_commit(pull_request.id)
    end
  end

  private

  def attributes
    { title: "Update docs", source_branch: "feature/docs", target_branch: "main" }
  end

  def with_branches
    with_git_root do
      repository = repositories(:meelting)
      create_bare_repository(repository, files: { "README.md" => "Old docs\n" })
      repository.git.create_ref("refs/heads/feature/docs", repository.head_sha)
      push_commit(repository, branch: "feature/docs", files: { "README.md" => "New docs\n" }, message: "Update docs")
      push_commit(repository, files: { "notes.txt" => "Target-only change\n" }, message: "Add notes")
      yield repository
    end
  end
end
