require "test_helper"

class TaskTest < ActiveSupport::TestCase
  test "validates status and priority against the supported values" do
    task = repositories(:meelting).tasks.new(title: "Implement task management", status: "unknown", priority: "critical")

    assert_not task.valid?
    assert_includes task.errors.attribute_names, :status
    assert_includes task.errors.attribute_names, :priority
  end

  test "only accepts assignees owned by the repository owner" do
    task = repositories(:meelting).tasks.new(title: "Owned task", assignee: users(:two))

    assert_not task.valid?
    assert_includes task.errors.attribute_names, :assignee
  end

  test "normalizes and globally reuses labels" do
    label = Label.create!(name: "Backend")

    assert_equal label, Label.find_or_create_by!(name: " backend ")
  end
end
