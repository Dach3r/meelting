require "test_helper"

class Contributions::CalendarTest < ActiveSupport::TestCase
  test "counts commits on the default branch, published tasks and pull requests for the owner" do
    with_git_root do
      users(:one).update!(email_address: "test@example.com")
      repository = repositories(:meelting)
      create_bare_repository(repository, files: { "README.md" => "# Meelting\n" })
      git = repository.git
      ada = Repository::Git::Identity.new(name: "Ada", email: "test@example.com")
      feature = git.commit_tree(git.mktree([]), message: "Feature", author: ada, committer: ada, parents: [repository.head_sha])
      git.create_ref("refs/heads/feature", feature)
      Task.create!(user: users(:one), title: "Published", status: :to_do, repositories: [repository])
      Task.create!(user: users(:one), title: "", status: :created, wizard_step: "repositories", wizard_status: "to_do")
      PullRequest.create!(user: users(:one), repository: repository, title: "Change", source_branch: "feature", target_branch: "main")

      calendar = Contributions::Calendar.call(users(:one))

      assert_equal 3, calendar.count(Time.zone.today)
      assert_equal 3, calendar.total
      activity = calendar.activity_on(Time.zone.today)
      assert_equal({ repository.name => 1 }, activity[:commits])
      assert_equal ["Published"], activity[:tasks]
      assert_equal ["Change"], activity[:pull_requests]
    end
  end

  test "visitors only count public repositories" do
    with_git_root do
      users(:two).update!(email_address: "test@example.com")
      create_bare_repository(repositories(:public_notes), files: { "README.md" => "# Notes\n" })
      create_bare_repository(repositories(:secret_notes), files: { "README.md" => "# Secret\n" })

      assert_equal 1, Contributions::Calendar.call(users(:two), public_only: true).total
      assert_equal 2, Contributions::Calendar.call(users(:two)).total
    end
  end

  test "hides private repository names and task titles from visitors" do
    with_git_root do
      users(:two).update!(email_address: "test@example.com")
      create_bare_repository(repositories(:public_notes), files: { "README.md" => "# Notes\n" })
      create_bare_repository(repositories(:secret_notes), files: { "README.md" => "# Secret\n" })
      Task.create!(user: users(:two), title: "Secret task", status: :to_do, repositories: [repositories(:secret_notes)])
      today = Time.zone.today

      visitor = Contributions::Calendar.call(users(:two), public_only: true).activity_on(today)
      owner = Contributions::Calendar.call(users(:two)).activity_on(today)

      assert_equal ["Notes"], visitor[:commits].keys
      assert_empty visitor[:tasks]
      assert_equal ["Secret notes", "Notes"].sort, owner[:commits].keys.sort
      assert_equal ["Secret task"], owner[:tasks]
    end
  end

  test "ranks days with contributions into quartile levels" do
    today = Date.new(2026, 11, 27)
    weeks = Contributions::Calendar.call(users(:one), today:).weeks
    counts = { today => 1, today - 1 => 2, today - 2 => 3, today - 3 => 9 }
    calendar = Contributions::Calendar::Result.new(weeks:, today:, counts:, quartiles: [1, 2, 3], activity: {})

    assert_equal [0, 1, 2, 3, 4], [calendar.level(today - 9), calendar.level(today), calendar.level(today - 1), calendar.level(today - 2), calendar.level(today - 3)]
  end

  test "counts active days and the longest streak up to today" do
    today = Date.new(2026, 11, 27)
    weeks = Contributions::Calendar.call(users(:one), today:).weeks
    counts = { today - 10 => 1, today - 4 => 2, today - 3 => 1, today - 2 => 5, today => 1 }
    calendar = Contributions::Calendar::Result.new(weeks:, today:, counts:, quartiles: [1, 2, 3], activity: {})

    assert_equal 5, calendar.active_days
    assert_equal 3, calendar.longest_streak
  end
end
