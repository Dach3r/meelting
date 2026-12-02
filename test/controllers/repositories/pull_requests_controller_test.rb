require "test_helper"

class Repositories::PullRequestsControllerTest < ActionDispatch::IntegrationTest
  test "opens a pull request with the source changes and accepts a general comment" do
    with_branches do |repository|
      sign_in_as users(:one)

      get new_repository_pull_request_path("ada", "meelting")
      assert_response :success
      assert_select "select[name='pull_request[target_branch]'] option[selected]", count: 0
      assert_select "select[name='pull_request[source_branch]'] option[value='feature/docs']"
      assert_select "ol > li", count: 3

      assert_difference "repository.pull_requests.count", 1 do
        post repository_pull_requests_path("ada", "meelting"), params: { pull_request: attributes }
      end
      assert_response :see_other
      pull_request = repository.pull_requests.sole
      follow_redirect!
      assert_select "h1", "Update docs"
      assert_select "#changes", count: 0

      get changes_repository_pull_request_path("ada", "meelting", pull_request)
      assert_response :success
      assert_select "[data-diff-line=addition] code", "+New docs"
      assert_select "[data-diff-line=addition] code", { text: "+Target-only change", count: 0 }

      post repository_pull_request_comments_path("ada", "meelting", pull_request),
        params: { pull_request_comment: { body: "Ready for review" } }
      assert_response :see_other
      follow_redirect!
      assert_select "#comments article p", "Ready for review"

      get repository_pull_requests_path("ada", "meelting")
      assert_select "a[aria-current=page][href=?]", repository_pull_requests_path("ada", "meelting")
      assert_select "#pull_requests a[href=?] b", repository_pull_request_path("ada", "meelting", pull_request), "Update docs"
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

  test "checks branch selections in a Turbo Frame without creating a pull request" do
    with_branches do |repository|
      sign_in_as users(:one)
      path = branch_check_repository_pull_requests_path("ada", "meelting")
      headers = { "Turbo-Frame" => "pull_request_branch_check" }

      assert_no_difference "repository.pull_requests.count" do
        get path, params: { source_branch: "feature/docs", target_branch: "main" }, headers: headers
        assert_response :success
        assert_select "turbo-frame#pull_request_branch_check p", I18n.t("pull_requests.branches_valid", locale: :es)

        preview_path = new_repository_pull_request_path("ada", "meelting", diff: "feature/docs...main")
        assert_select "turbo-frame#pull_request_branch_check a[href=?][data-turbo-action=advance]", preview_path, "Ver cambios"

        get preview_path, headers: headers
        assert_response :success
        assert_select "turbo-frame#pull_request_branch_check #changes [data-diff-line=addition] code", "+New docs"
        assert_select "turbo-frame#pull_request_branch_check #changes summary", { text: "notes.txt", count: 0 }

        get preview_path
        assert_select "select[name='pull_request[source_branch]'] option[selected][value='feature/docs']"
        assert_select "select[name='pull_request[target_branch]'] option[selected][value='main']"

        get path, params: { source_branch: "main", target_branch: "main" }, headers: headers
        assert_response :success
        assert_select "turbo-frame#pull_request_branch_check li", count: 1

        get path, params: { source_branch: "", target_branch: "main" }, headers: headers
        assert_response :success
        assert_select "turbo-frame#pull_request_branch_check p, turbo-frame#pull_request_branch_check li", count: 0
      end

      sign_in_as users(:two)
      get path, params: { source_branch: "feature/docs", target_branch: "main" }, headers: headers
      assert_response :not_found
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

      get commits_repository_pull_request_path("ada", "meelting", pull_request)
      assert_response :not_found

      assert_no_difference "PullRequestComment.count" do
        post repository_pull_request_comments_path("ada", "meelting", pull_request),
          params: { pull_request_comment: { body: "Comment" } }
        assert_response :not_found
      end
    end
  end

  test "only the owner can close an open pull request and a closed pull request cannot merge" do
    with_branches do |repository|
      repository.update!(visibility: :public)
      pull_request = repository.pull_requests.create!(attributes.merge(user: users(:one)))
      close_path = close_repository_pull_request_path("ada", "meelting", pull_request)
      merge_path = repository_pull_request_merge_path("ada", "meelting", pull_request)
      target = repository.head_sha

      sign_in_as users(:two)
      patch close_path
      assert_response :not_found
      assert_nil pull_request.reload.closed_at

      sign_in_as users(:one)
      get repository_pull_request_path("ada", "meelting", pull_request)
      assert_select "button[type=button][data-action='confirmation-dialog#open'][aria-haspopup=dialog]", text: "Cerrar solicitud de cambios"
      assert_select "dialog form[action=?] button[type=submit]", close_path, text: "Cerrar solicitud de cambios"

      patch close_path
      assert_response :see_other
      assert pull_request.reload.closed_at?
      follow_redirect!
      assert_select "header span", text: "Cerrado"
      assert_select "form[action=?]", close_path, count: 0
      assert_select "span.pull-request-closed", text: "Cerrado"
      assert_select "p", text: "Cerrado"
      assert_select "button.pull-request-closed", count: 0
      assert_select "form[action=?]", merge_path, count: 0

      post merge_path, params: { merge: { source: repository.commit_for("feature/docs"), target: target } }
      assert_equal I18n.t("pull_requests.merge_results.closed", locale: :es), flash[:alert]
      assert_equal target, repository.head_sha

      get repository_pull_requests_path("ada", "meelting")
      assert_select "span", text: "Cerrado"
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
      message = IO.popen(["git", "--git-dir=#{repository.git_path}", "show", "-s", "--format=%B", merged], &:read)
      assert_equal "Merge pull request ##{pull_request.id} from ada/feature/docs\n\nUpdate docs", message.strip
      assert_equal "New docs\n", repository.git.blob_at(merged, "README.md")
      assert_equal "Target-only change\n", repository.git.blob_at(merged, "notes.txt")
      assert_equal merged, repository.git.pull_request_merge_commit(pull_request.id)

      post path, params: { merge: review }
      assert_equal I18n.t("pull_requests.merge_results.already_merged", locale: :es), flash[:alert]
      assert_equal merged, repository.head_sha

      assert system("git", "--git-dir=#{repository.git_path}", "update-ref", "-d", "refs/heads/feature/docs")
      follow_redirect!
      assert_select "a[href=?]", repository_commit_diff_path("ada", "meelting", merged, back_url: repository_pull_request_path("ada", "meelting", pull_request))
      assert_select "header .pull-request-merged", text: /Fusionado/
      assert_select "button.pull-request-merged[disabled]", text: /Fusionado/
      assert_select "form[action=?]", path, count: 0
      assert_select "#changes", count: 0

      get changes_repository_pull_request_path("ada", "meelting", pull_request)
      assert_response :success
      assert_select "[data-diff-line=addition] code", "+New docs"

      push_commit(repository, files: { "later.txt" => "Later\n" }, message: "Advance main")
      commits_path = commits_repository_pull_request_path("ada", "meelting", pull_request)
      get commits_path
      assert_response :success
      assert_select "a[href=?][aria-current=page] span", commits_path, "1"
      assert_select "#pull_request_commits li", count: 1
      assert_select "#pull_request_commits li[data-commit=?] a[href=?]",
        review[:source], repository_commit_diff_path("ada", "meelting", review[:source], back_url: commits_path), text: "Update docs"
    end
  end

  test "only the owner can revert a merge and the revert preserves subsequent changes" do
    with_branches do |repository|
      repository.update!(visibility: :public)
      pull_request = repository.pull_requests.create!(attributes.merge(user: users(:one)))
      sign_in_as users(:one)
      merge = merge_docs(repository, pull_request)
      path = repository_pull_request_revert_path("ada", "meelting", pull_request)
      commit_path = repository_commit_diff_path("ada", "meelting", merge)

      get repository_commits_path("ada", "meelting")
      assert_select "[data-commit] span", text: "Merge", count: 1
      assert_select "[data-commit=?] span", merge, text: "Merge"
      get repository_pull_request_path("ada", "meelting", pull_request)
      assert_select "dialog form[action=?]", path

      sign_in_as users(:two)
      get commit_path
      assert_select "button", text: "Revertir merge", count: 0
      post path
      assert_response :not_found
      assert_equal merge, repository.head_sha

      sign_in_as users(:one)
      get commit_path
      assert_select "dialog form[action=?]", "#{path}?from=commit"
      push_commit(repository, files: { "later.txt" => "Later\n" }, message: "Advance main")
      target = repository.head_sha
      post path, params: { from: "commit" }
      assert_redirected_to commit_path
      assert_equal I18n.t("pull_requests.revert_results.reverted", locale: :es), flash[:notice]

      revert = repository.head_sha
      assert_equal [target], repository.git.commit_parents(revert)
      assert_equal "Old docs\n", repository.git.blob_at(revert, "README.md")
      assert_equal "Target-only change\n", repository.git.blob_at(revert, "notes.txt")
      assert_equal "Later\n", repository.git.blob_at(revert, "later.txt")
      assert_equal merge, repository.git.pull_request_merge_commit(pull_request.id)
      assert_equal revert, repository.git.pull_request_revert_commit(pull_request.id)
      follow_redirect!
      assert_select "a", text: "Ver revert #{revert.first(7)}"

      post path
      assert_equal I18n.t("pull_requests.revert_results.already_reverted", locale: :es), flash[:alert]
      assert_equal revert, repository.head_sha
    end
  end

  test "a conflicting revert leaves the target branch and revert record intact" do
    with_branches do |repository|
      pull_request = repository.pull_requests.create!(attributes.merge(user: users(:one)))
      sign_in_as users(:one)
      merge = merge_docs(repository, pull_request)
      push_commit(repository, files: { "README.md" => "Later docs\n" }, message: "Change docs again")
      target = repository.head_sha

      get repository_pull_request_path("ada", "meelting", pull_request)
      assert_select "button", text: "Revertir merge", count: 0
      assert_select "a", text: "Ver commit de fusión #{merge.first(7)}"

      get repository_commit_diff_path("ada", "meelting", merge)
      assert_select "button", text: "Revertir merge", count: 0

      post repository_pull_request_revert_path("ada", "meelting", pull_request)
      assert_equal I18n.t("pull_requests.revert_results.conflict", locale: :es), flash[:alert]
      assert_equal target, repository.head_sha
      assert_nil repository.git.pull_request_revert_commit(pull_request.id)
    end
  end

  test "warns about conflicts before creation and enables merging after resolution" do
    with_branches do |repository|
      sign_in_as users(:one)
      push_commit(repository, files: { "README.md" => "Conflicting docs\n" }, message: "Change docs on main")

      conflict = I18n.t("pull_requests.merge_results.conflict", locale: :es)
      get branch_check_repository_pull_requests_path("ada", "meelting"),
        params: attributes.slice(:source_branch, :target_branch),
        headers: { "Turbo-Frame" => "pull_request_branch_check" }
      assert_select "turbo-frame#pull_request_branch_check p", I18n.t("pull_requests.preview_conflict", locale: :es)
      assert_select "turbo-frame#pull_request_branch_check a", "Ver cambios"

      assert_difference "repository.pull_requests.count", 1 do
        post repository_pull_requests_path("ada", "meelting"), params: { pull_request: attributes }
      end
      assert_response :see_other
      pull_request = repository.pull_requests.sole
      merge_path = repository_pull_request_merge_path("ada", "meelting", pull_request)
      follow_redirect!
      assert_select "p", conflict
      assert_select "form[action=?]", merge_path, count: 0

      push_commit(repository, branch: "feature/docs", files: { "README.md" => "Conflicting docs\n" }, message: "Resolve docs conflict")
      get repository_pull_request_path("ada", "meelting", pull_request)
      assert_select "form[action=?]", merge_path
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

  test "shows the conversation with tab counts, participants and the closed notice" do
    with_branches do |repository|
      repository.update!(visibility: :public)
      pull_request = repository.pull_requests.create!(attributes.merge(user: users(:one)))
      pull_request.update!(closed_at: Time.current)
      pull_request.comments.create!(user: users(:two), body: "Looks good")
      sign_in_as users(:one)

      conversation_path = repository_pull_request_path("ada", "meelting", pull_request)
      changes_path = changes_repository_pull_request_path("ada", "meelting", pull_request)
      get conversation_path
      assert_response :success
      assert_select "h1", "Update docs"
      assert_select "a[href=?][aria-current=page] span", conversation_path, "1"
      assert_select "a[href=?] span", changes_path, "1"
      assert_select "#comments article", count: 1
      assert_select "aside section", count: 3
      assert_select "p", I18n.t("pull_requests.closed_notice", locale: :es)
      assert_select "#changes", count: 0
      assert_select "aside#file_tree", count: 0

      get changes_path
      assert_response :success
      assert_select "a[href=?][aria-current=page] span", changes_path, "1"
      assert_select "a[href=?] span", conversation_path, "1"
      assert_select "#changes summary", "README.md"
      assert_select "aside#file_tree input[type=search][data-diff-files-target=input]"
      links = assert_select "aside#file_tree a[data-action='diff-files#reveal']", text: "README.md", count: 1
      assert_select "#changes details[id=?]", links.first["href"].delete_prefix("#"), count: 1
      assert_select "#comments", count: 0
      assert_select "p", text: I18n.t("pull_requests.closed_notice", locale: :es), count: 0
    end
  end

  test "filters pull requests by status and counts each status" do
    with_branches do |repository|
      sign_in_as users(:one)
      repository.pull_requests.create!(attributes.merge(user: users(:one), created_at: 1.day.ago))
      closed = repository.pull_requests.create!(attributes.merge(title: "Closed docs", user: users(:one), closed_at: Time.current))

      get repository_pull_requests_path("ada", "meelting")
      assert_select "nav a[aria-current=page] span", "2"
      assert_select "#pull_requests > li", count: 2

      get repository_pull_requests_path("ada", "meelting", status: "closed")
      assert_select "nav a[aria-current=page] span", "1"
      assert_select "#pull_requests > li", count: 1
      selected_path = repository_pull_request_path("ada", "meelting", closed, status: "closed")
      assert_select "#pull_requests a[href=?]", selected_path do
        assert_select "b.truncate[title='Closed docs']", "Closed docs"
        assert_select "span", "#2"
        assert_select "time[datetime=?]", closed.created_at.iso8601
      end
      get selected_path
      assert_response :success
      assert_select "#pull_requests a[href=?][aria-current=true]", selected_path
      assert_select "h1", "Closed docs"
      assert_select "a[href=?]", changes_repository_pull_request_path("ada", "meelting", closed, status: "closed")

      get repository_pull_requests_path("ada", "meelting", q: "  CLOSED  ")
      assert_select "input[type=search][name=q][value=CLOSED]"
      assert_select "nav a[aria-current=page] span", "1"
      assert_select "#pull_requests > li", count: 1
      assert_select "#pull_requests a[href=?] b", repository_pull_request_path("ada", "meelting", closed, q: "CLOSED"), "Closed docs"

      get repository_pull_requests_path("ada", "meelting", status: "merged")
      assert_select "#pull_requests", count: 0
      assert_select "p", I18n.t("pull_requests.filters.empty", locale: :es)

      frame = { "Turbo-Frame" => "pull_request_results" }
      index_path = repository_pull_requests_path("ada", "meelting")
      assert_select "form[action=?][data-turbo-frame=pull_request_results]", index_path do
        assert_select "input[name=q][data-action='input->live-search#schedule']"
      end

      get index_path, params: { status: "closed", q: "Update" }, headers: frame
      assert_response :success
      assert_select "turbo-frame#pull_request_results[target=_top]" do
        assert_select "form[role=search]", count: 0
        assert_select "#pull_requests", count: 0
        assert_select "nav a[aria-current=page] span", "0"
        assert_select "p", I18n.t("pull_requests.filters.empty", locale: :es)
      end

      get selected_path, params: { q: "" }, headers: frame
      assert_response :success
      assert_select "turbo-frame#pull_request_results #pull_requests > li", count: 1
      assert_select "turbo-frame#pull_request_results #pull_requests a[href=?][aria-current=true]", selected_path
    end
  end

  private

  def merge_docs(repository, pull_request)
    post repository_pull_request_merge_path("ada", "meelting", pull_request),
      params: { merge: { source: repository.commit_for("feature/docs"), target: repository.head_sha } }
    assert_equal I18n.t("pull_requests.merge_results.merged", locale: :es), flash[:notice]
    repository.head_sha
  end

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
