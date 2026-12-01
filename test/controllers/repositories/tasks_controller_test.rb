require "test_helper"

class Repositories::TasksControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as users(:one)
    @repository = repositories(:meelting)
    @path = repository_tasks_path("ada", "meelting")
  end

  test "opens the details step when starting a task" do
    get new_repository_task_path("ada", "meelting")

    assert_response :success
    assert_select 'form[data-controller="task-wizard"] nav ol li button[data-task-wizard-target="railItem"]', count: 3
    assert_select 'form[data-controller="task-wizard"] section[data-task-wizard-target="step"]', count: 3
    assert_select 'section[data-task-wizard-target="step"]:not([hidden])', count: 1 do
      assert_select 'input[name="task[title]"]'
    end
  end

  test "creates a task with status, priority, owner assignment and repository labels" do
    labels = %w[backend planning].map { |name_| @repository.labels.create!(name: name_) }
    assert_difference "Task.count", 1 do
      post @path, params: { task: { title: " Ship Tasks ", description: "Create a usable task tracker", status: "to_do", priority: "urgent", assignee: "User:#{users(:one).id}", label_ids: labels.map(&:id) } }
    end

    task = @repository.tasks.order(:created_at).last
    assert_redirected_to repository_task_path("ada", "meelting", task)
    assert_equal "Ship Tasks", task.title
    assert_equal "urgent", task.priority
    assert_equal users(:one), task.assignee
    assert_equal %w[backend planning], task.labels.order(:name).pluck(:name)
  end

  test "assigns a task to an agent and filters the task list" do
    agent = users(:one).agents.create!(name: "OpenCode")
    task = @repository.tasks.create!(title: "Agent task", assignee: agent, priority: "high")

    get @path, params: { priority: "high", assignee_id: agent.id }

    assert_response :success
    assert_select "a[href=?]", repository_task_path("ada", "meelting", task), "Agent task"
  end

  test "rejects agents owned by another user" do
    agent = users(:two).agents.create!(name: "Other agent")

    assert_no_difference "Task.count" do
      post @path, params: { task: { title: "Invalid assignment", assignee: "Agent:#{agent.id}" } }
    end

  test "shows the selected task detail beside the list and defaults to the first task" do
    first = @repository.tasks.create!(title: "First task", priority: "urgent")
    second = @repository.tasks.create!(title: "Second task", priority: "low", description: "Second body")
    second.comments.create!(user: users(:one), body: "Looks good")

    get @path
    assert_select "article h2", first.title

    get @path, params: { selected: second.id }
    assert_response :success
    assert_select "nav a[aria-current=true]", count: 1 do
      assert_select "b", second.title
    end
    assert_select "article h2", second.title
    assert_select "article", text: /Second body.*Looks good/m
    assert_select "article form[action=?]", repository_task_comments_path("ada", "meelting", second)
  end

  test "falls back to the first task when the selected one is unknown" do
    task = @repository.tasks.create!(title: "Mine")

    get @path, params: { selected: SecureRandom.uuid }

    assert_response :success
    assert_select "article h2", task.title
  end

    assert_response :unprocessable_entity
    assert_select 'section[data-task-wizard-target="step"]:not([hidden])', count: 1 do
      assert_select 'select[name="task[assignee]"]'
    end
  end

  test "adds comments to a task" do
    task = @repository.tasks.create!(title: "Document behavior")

    assert_difference "TaskComment.count", 1 do
      post repository_task_comments_path("ada", "meelting", task), params: { task_comment: { body: "  Add an example.  " } }
    end

    assert_redirected_to repository_task_path("ada", "meelting", task, anchor: "comments")
    assert_equal "Add an example.", task.comments.sole.body
  end

  test "allows users to view another owner's public repository tasks" do
    sign_in_as users(:one)
    public_path = repository_tasks_path("alan", "notes")

    get public_path

    assert_response :success
  end

  test "hides private tasks when there is no session" do
    sign_out

    get @path

    assert_response :not_found
  end
end
