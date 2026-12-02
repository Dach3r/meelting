require "test_helper"

class Users::TasksControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as users(:one)
    @repository = repositories(:meelting)
    @path = user_tasks_path("ada")
  end

  test "opens the repositories step first when no repository is given" do
    with_git_root do
      create_bare_repository(@repository, files: { "README.md" => "# Meelting\n" })
      get new_user_task_path("ada")
      follow_redirect!

      assert_response :success
      assert_select 'form[data-controller="task-wizard"] nav ol li button[data-task-wizard-target="railItem"]', count: 4
      assert_select 'form[data-controller="task-wizard"] section[data-task-wizard-target="step"]', count: 4
      assert_select 'section[data-task-wizard-target="step"]:not([hidden])', count: 1 do
        assert_select '[data-controller="repository-grid"] input[type=checkbox][name="task[repository_ids][]"]'
        assert_select 'input[name="task[title]"]', count: 0
      end
    end
  end

  test "preselects the repository from the query in the repositories step" do
    with_git_root do
      create_bare_repository(@repository, files: { "README.md" => "# Meelting\n" })
      get new_user_task_path("ada", repository: @repository.slug)
      follow_redirect!

      assert_response :success
      assert_select 'section[data-task-wizard-target="step"]', count: 4
      draft = users(:one).tasks.created.sole
      assert_select "a[href=?][data-turbo-method=delete]", draft_user_task_path("ada", draft, repository: @repository.slug), text: "Cancelar"
      assert_select 'section[data-task-wizard-target="step"]:not([hidden])', count: 1 do
        assert_select 'input[type=checkbox][checked][name="task[repository_ids][]"][value=?]', @repository.id.to_s
      end
    end
  end

  test "creates a task with status, priority, owner assignment and repository labels" do
    labels = %w[backend planning].map { |name_| @repository.labels.create!(name: name_) }
    assert_difference "Task.count", 1 do
      post @path, params: { task: { title: " Ship Tasks ", description: "Create a usable task tracker", status: "to_do", priority: "urgent", assignee: "User:#{users(:one).id}", repository_ids: [@repository.id], label_ids: labels.map(&:id) } }
    end

    task = @repository.tasks.order(:created_at).last
    assert_response :see_other
    assert_redirected_to user_task_path("ada", task)
    assert_equal "Ship Tasks", task.title
    assert_equal "urgent", task.priority
    assert_equal users(:one), task.assignee
    assert_equal %w[backend planning], task.labels.order(:name).pluck(:name)

    follow_redirect!

    assert_response :success
    assert_select "h1", "Ship Tasks"
    assert_select "#comments h2 span", "0"
  end

  test "assigns a task to an agent and filters the task list" do
    agent = users(:one).agents.create!(name: "OpenCode")
    task = users(:one).tasks.create!(repositories: [@repository], title: "Agent task", assignee: agent, priority: "high")

    get @path, params: { priority: "high", assignee_id: agent.id }

    assert_response :success
    assert_select "nav a[href=?]", user_task_path("ada", task, priority: "high", assignee_id: agent.id)
  end

  test "shows a prompt until a task is selected" do
    first = users(:one).tasks.create!(repositories: [@repository], title: "First task", priority: "urgent")
    second = users(:one).tasks.create!(repositories: [@repository], title: "Second task", priority: "low", description: "Second body")
    second.comments.create!(user: users(:one), body: "Looks good")

    get @path
    assert_response :success
    assert_select "h1#tasks-select-title"
    assert_select "article h1", count: 0
    assert_select "nav a[aria-current=true]", count: 0
    assert_select "nav a[href=?]", user_task_path("ada", first)
    assert_select "nav a[href=?]", user_task_path("ada", second)

    get user_task_path("ada", second)
    assert_response :success
    assert_select "#tasks-select-title", count: 0
    assert_select "nav a[aria-current=true]", count: 1 do
      assert_select "b", second.title
    end
    assert_select "article h1", second.title
    assert_select "article", text: /Second body.*Looks good/m
    assert_select "article form[action=?]", user_task_comments_path("ada", second)
  end

  test "searches task titles in a Turbo Frame while preserving filters and selection" do
    task = users(:one).tasks.create!(repositories: [@repository], title: "Verify 100% completion", priority: :high)
    other = users(:one).tasks.create!(repositories: [@repository], title: "Verify completion", priority: :high)
    users(:one).tasks.create!(repositories: [@repository], title: "Verify 100% progress", priority: :low)
    task_path = user_task_path("ada", task)
    frame = { "Turbo-Frame" => "task_results" }

    get task_path, params: { priority: "high" }
    assert_select "form[action=?][data-turbo-frame=task_results]", task_path do
      assert_select "input[name=priority][value=high]"
      assert_select "input[name=q][data-action='input->live-search#schedule']"
    end

    get task_path, params: { priority: "high", q: "  VERIFY 100%  " }, headers: frame
    assert_response :success
    assert_select "turbo-frame#task_results[target=_top]" do
      assert_select "nav[aria-label=?] a", I18n.t("tasks.title", locale: :es), count: 1
      assert_select "nav a[href=?][aria-current=true]", user_task_path("ada", task, priority: "high", q: "VERIFY 100%")
    end

    get @path, params: { priority: "high", q: "missing" }, headers: frame
    assert_response :success
    assert_select "turbo-frame#task_results p", I18n.t("tasks.no_matches", locale: :es)

    get task_path, params: { priority: "high", q: "" }, headers: frame
    assert_response :success
    assert_select "turbo-frame#task_results nav[aria-label=?] a", I18n.t("tasks.title", locale: :es), count: 2
    assert_select "turbo-frame#task_results a[href=?]", user_task_path("ada", other, priority: "high")
  end

  test "shows creation and status controls and updates status counts for the search" do
    pending = users(:one).tasks.create!(repositories: [@repository], title: "Verify workflow", status: :to_do)
    users(:one).tasks.create!(repositories: [@repository], title: "Verify deployment", status: :completed)
    users(:one).tasks.create!(repositories: [@repository], title: "Write docs", status: :to_do)
    new_path = new_user_task_path("ada")
    filter_label = I18n.t("tasks.filters.status_label", locale: :es)

    get @path
    assert_response :success
    assert_select "aside header h2", I18n.t("tasks.title", locale: :es)
    assert_select "aside header a[href=?]", new_path
    assert_select "summary[aria-label=?]", filter_label

    get @path, params: { q: "Verify", status: "to_do" }, headers: { "Turbo-Frame" => "task_results" }
    assert_response :success
    assert_select "nav[aria-label=?]", filter_label do
      assert_select "a[aria-current=page][href=?] span.tabular-nums", user_tasks_path("ada", q: "Verify", status: "to_do"), text: "1"
      assert_select "a[href=?] span.tabular-nums", user_tasks_path("ada", q: "Verify"), text: "2"
      assert_select "a[href=?] span.tabular-nums", user_tasks_path("ada", q: "Verify", status: "completed"), text: "1"
    end
    assert_select "nav[aria-label=?] a", I18n.t("tasks.title", locale: :es), count: 1 do
      assert_select "b", pending.title
    end
  end

  test "returns not found for an unknown task id" do
    get user_task_path("ada", SecureRandom.uuid)

    assert_response :not_found
  end

  test "cancels a task without changing its details or removing its comments" do
    task = users(:one).tasks.create!(repositories: [@repository], title: "Document behavior", status: :in_progress)
    task.comments.create!(user: users(:one), body: "Keep this context")
    cancel_path = cancel_user_task_path("ada", task)

    get user_task_path("ada", task)
    dialog_id = ActionView::RecordIdentifier.dom_id(task, :cancel)
    assert_select "button[type=button].text-danger[aria-controls=?][data-action='confirmation-dialog#open']", dialog_id
    assert_select "dialog[id=?]", dialog_id do
      assert_select "form[action=?]", cancel_path do
        assert_select "input[name=_method][value=patch]"
        assert_select "button[type=submit].text-danger"
      end
    end

    patch cancel_path, params: { task: { title: "Unexpected change" } }
    assert_response :see_other
    assert task.reload.canceled?
    assert_equal "Document behavior", task.title

    follow_redirect!
    assert_response :success
    assert_select "form[action=?]", cancel_path, count: 0
    assert_select "#comments article", text: /Keep this context/
  end

  test "rejects cancellation by a user who does not own the repository" do
    task = users(:two).tasks.create!(repositories: [repositories(:public_notes)], title: "Another owner's task")

    patch cancel_user_task_path("alan", task)

    assert_response :not_found
    assert task.reload.to_do?
  end

  test "requires DeepSeek only for tasks assigned to an agent" do
    agent = users(:one).agents.create!(name: "OpenCode")
    assignee = "Agent:#{agent.id}"

    get new_user_task_path("ada")
    follow_redirect!
    draft = users(:one).tasks.created.sole
    assert_select "input[type=radio][name=?][value=?][disabled]", "task[assignee]", assignee
    assert_select "a[href=?]", provider_credentials_path(back_url: user_task_wizard_path("ada", draft, :assignee))

    assert_no_difference "Task.count" do
      post @path, params: { task: { title: "Agent task", assignee: assignee } }
    end
    assert_response :unprocessable_entity

    assert_difference "Task.count", 1 do
      post @path, params: { task: { title: "Manual task" } }
    end

    users(:one).provider_credentials.create!(provider: :deepseek, api_key: "test-key")
    assert_difference "Task.count", 1 do
      post @path, params: { task: { title: "Agent task", assignee: assignee } }
    end
  end

  test "rejects agents owned by another user" do
    agent = users(:two).agents.create!(name: "Other agent")

    assert_no_difference "Task.count" do
      post @path, params: { task: { title: "Invalid assignment", assignee: "Agent:#{agent.id}" } }
    end

    assert_response :unprocessable_entity
    assert_select 'section[data-task-wizard-target="step"]:not([hidden])', count: 1 do
      assert_select 'input[type=radio][name="task[assignee]"]'
    end
  end

  test "adds comments to a task" do
    task = users(:one).tasks.create!(repositories: [@repository], title: "Document behavior")

    assert_difference "TaskComment.count", 1 do
      post user_task_comments_path("ada", task), params: { task_comment: { body: "  Add an example.  " } }
    end

    assert_redirected_to user_task_path("ada", task, anchor: "comments")
    assert_equal "Add an example.", task.comments.sole.body

    follow_redirect!

    assert_response :success
    assert_select "#comments article", count: 1 do
      assert_select "small", text: /#{Regexp.escape(users(:one).full_name)}/
    end
  end

  test "allows users to view another owner's public repository tasks" do
    sign_in_as users(:one)
    task = users(:two).tasks.create!(title: "Public work", repositories: [repositories(:public_notes)])
    get user_task_path("alan", task)

    assert_response :success
  end

  test "creates a task across the owner's repositories and filters from legacy links" do
    other = users(:one).repositories.create!(name: "Android", default_branch: "main")
    users(:one).tasks.create!(title: "Only Android", repositories: [other])
    post @path, params: { task: { title: "Shared work", repository_ids: [@repository.id, other.id] } }

    task = users(:one).tasks.find_by!(title: "Shared work")
    assert_equal [@repository.id, other.id].sort, task.repository_ids.sort
    assert_redirected_to user_task_path("ada", task)

    get repository_tasks_path("ada", "meelting")
    assert_redirected_to user_tasks_path("ada", repository: "meelting")
    follow_redirect!
    assert_select "nav a[href=?]", user_task_path("ada", task, repository: "meelting")
    assert_select "nav b", text: "Only Android", count: 0

    get repository_task_path("ada", "meelting", task)
    assert_redirected_to user_task_path("ada", task, repository: "meelting")
  end

  test "rejects a repository that belongs to another owner" do
    assert_no_difference "Task.count" do
      post @path, params: { task: { title: "Invalid repository", repository_ids: [repositories(:public_notes).id] } }
    end

    assert_response :unprocessable_entity
  end

  test "hides a mixed-visibility task from a visitor viewing a public repository" do
    public_repo = users(:one).repositories.create!(name: "Public mobile", default_branch: "main", visibility: :public)
    task = users(:one).tasks.create!(title: "Private integration", repositories: [@repository, public_repo])
    sign_in_as users(:two)

    get user_tasks_path("ada", repository: public_repo.slug)
    assert_response :success
    assert_select "nav b", text: task.title, count: 0

    get user_task_path("ada", task)
    assert_response :not_found
  end

  test "hides private tasks when there is no session" do
    sign_out

    get @path

    assert_response :not_found
  end
end
