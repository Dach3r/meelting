require "test_helper"

class Users::TaskDraftsControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:one) }

  test "initializes and resumes a draft with the current and next steps" do
    get new_user_task_path("ada")
    draft = users(:one).task_draft
    assert draft.created?
    assert_equal "repositories", draft.step
    assert_equal "details", draft.next_step

    patch user_task_draft_path("ada", "classification"), params: {
      revision: 10, task: { title: "Draft title", description: "Saved text", priority: "high" }
    }
    assert_response :no_content
    assert_equal %w[classification assignee], [draft.reload.step, draft.next_step]

    patch user_task_draft_path("ada", "details"), params: { revision: 9, task: { title: "Old value" } }
    get new_user_task_path("ada")
    assert_response :success
    assert_select "input[name='task[title]'][value='Draft title']"
    assert_select "section[data-wizard-step=classification]:not([hidden])"
  end

  test "publishing clears the draft and ignores a late autosave" do
    patch user_task_draft_path("ada", "assignee"), params: { revision: 10, task: { title: "Publish me" } }
    assert_response :no_content
    assert_nil users(:one).task_draft.next_step

    assert_difference "Task.count", 1 do
      post user_tasks_path("ada"), params: { draft_revision: 11, task: { title: "Publish me", status: "in_progress" } }
    end
    assert_response :see_other

    patch user_task_draft_path("ada", "assignee"), params: { revision: 10, task: { title: "Publish me" } }
    assert users(:one).task_draft.reload.submitted?
    assert_empty users(:one).task_draft.values
    assert users(:one).tasks.find_by!(title: "Publish me").in_progress?
  end

  test "does not accept another owner's draft or an unknown step" do
    assert_no_difference "TaskDraft.count" do
      patch user_task_draft_path("alan", "details"), params: { revision: 10, task: { title: "Not mine" } }
      assert_response :not_found
      patch user_task_draft_path("ada", "unknown"), params: { revision: 10, task: { title: "Invalid" } }
      assert_response :not_found
    end
  end
end
