require "test_helper"
require "rake"

class TaskDraftsTest < ActiveSupport::TestCase
  test "purges only abandoned tasks that are still created" do
    owner = users(:one)
    abandoned = owner.tasks.create!(title: "Old draft", status: :created, wizard_step: "details", wizard_status: "to_do", updated_at: 31.days.ago)
    current = owner.tasks.create!(title: "Recent draft", status: :created, wizard_step: "details", wizard_status: "to_do")
    in_progress = owner.tasks.create!(title: "Active work", status: :in_progress, updated_at: 31.days.ago)

    rake = Rake::Application.new
    Rake.with_application(rake) do
      Rake::Task.define_task(:environment)
      load Rails.root.join("lib/tasks/task_drafts.rake")
      capture_io { rake["tasks:purge_drafts"].invoke }
    end

    assert_not Task.exists?(abandoned.id)
    assert Task.exists?(current.id)
    assert in_progress.reload.in_progress?
  end
end
