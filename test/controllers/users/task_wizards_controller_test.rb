require "test_helper"

class Users::TaskWizardsControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:one) }

  test "starts separate drafts and resumes the correct one by URL" do
    first = start_draft
    second = start_draft
    assert_not_equal first.id, second.id
    assert_equal "repositories", first.wizard_step
    assert_equal :details, first.wizard_next_step

    save_draft(first, :classification, revision: 10, title: "First")
    save_draft(second, :details, revision: 11, title: "Second")
    save_draft(first, :details, revision: 9, title: "Stale")
    assert_equal "classification", first.reload.wizard_step
    assert_equal :assignee, first.wizard_next_step
    assert_equal "Second", second.reload.title

    get user_task_wizard_path("ada", first, first.wizard_step)
    assert_response :success
    assert_select "input[name='task[title]'][value='First']"
    assert_select "section[data-wizard-step=classification]:not([hidden])"

    get drafts_user_tasks_path("ada")
    assert_select "a[href=?]", user_task_wizard_path("ada", first, :classification), text: "First"
    assert_select "a[href=?]", user_task_wizard_path("ada", second, :details), text: "Second"
  end

  test "publishes the same record and blocks late autosave" do
    draft = start_draft
    save_draft(draft, :assignee, revision: 10, title: "Publish me")

    assert_no_difference "Task.count" do
      patch user_task_wizard_path("ada", draft, :assignee), params: {
        publish: "1", draft_revision: 11, task: { title: "Publish me", priority: "medium", status: "in_progress" }
      }
    end
    assert_redirected_to user_task_path("ada", draft)
    assert draft.reload.in_progress?
    assert_nil draft.wizard_step

    patch user_task_wizard_path("ada", draft, :assignee), params: { revision: 10, task: { title: "Late save" } }
    assert_response :not_found
    assert_equal "Publish me", draft.reload.title
  end

  test "keeps drafts private and inaccessible through ordinary task routes" do
    draft = start_draft

    get user_task_path("ada", draft)
    assert_response :not_found
    get user_task_wizard_path("ada", draft, :unknown)
    assert_response :not_found

    sign_in_as users(:two)
    get user_task_wizard_path("ada", draft, :details)
    assert_response :not_found
    get drafts_user_tasks_path("ada")
    assert_response :not_found
  end

  private

  def start_draft
    get new_user_task_path("ada")
    assert_response :redirect
    Task.created.find_by!(id: response.location.split("/")[-3])
  end

  def save_draft(task, step, revision:, title:)
    patch user_task_wizard_path("ada", task, step), params: {
      revision: revision, task: { title: title, priority: "medium", status: "to_do" }
    }
    assert_response :no_content
  end
end
