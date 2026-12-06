module Contributions
  # A user's contributions per day over the last year, counted as GitHub does: commits authored on
  # each repository's default branch, tasks created and pull requests opened. Visitors only count
  # public repositories and tasks.
  class Calendar
    WEEKS = 53
    LEVELS = 4
    QUARTILES = [0.25, 0.5, 0.75].freeze
    NO_ACTIVITY = { commits: {}.freeze, tasks: [].freeze, pull_requests: [].freeze }.freeze

    Result = Data.define(:weeks, :today, :counts, :quartiles, :activity) do
      def count(date)
        counts.fetch(date, 0)
      end

      def total
        counts.values.sum
      end

      def active_days
        counts.values.count(&:positive?)
      end

      def longest_streak
        best = current = 0
        weeks.flatten.each do |date|
          break if date > today

          current = count(date).positive? ? current + 1 : 0
          best = [best, current].max
        end
        best
      end

      def activity_on(date)
        activity.fetch(date, NO_ACTIVITY)
      end

      def level(date)
        value = count(date)
        return 0 if value.zero?

        rank = quartiles.index { value <= it }
        rank ? rank + 1 : LEVELS
      end
    end

    def self.call(user, public_only: false, today: Time.zone.today)
      new(user, public_only:, today:).call
    end

    def initialize(user, public_only:, today:)
      @user = user
      @public_only = public_only
      @today = today
    end

    def call
      activity = {}
      commit_entries.each { |date, repository_name| day(activity, date)[:commits][repository_name] += 1 }
      task_entries.each { |date, title| day(activity, date)[:tasks] << title }
      pull_request_entries.each { |date, title| day(activity, date)[:pull_requests] << title }

      counts = activity.transform_values { |entry| entry[:commits].values.sum + entry[:tasks].size + entry[:pull_requests].size }
      Result.new(weeks:, today:, counts:, quartiles: quartiles_of(counts.values), activity:)
    end

    private

    attr_reader :user, :public_only, :today

    def day(activity, date)
      activity[date] ||= { commits: Hash.new(0), tasks: [], pull_requests: [] }
    end

    def first_day
      @first_day ||= (today - (WEEKS - 1).weeks).beginning_of_week(:sunday)
    end

    def since
      first_day.in_time_zone
    end

    def weeks
      Array.new(WEEKS) { |week_| Array.new(7) { |day_| first_day + (week_ * 7) + day_ } }
    end

    def commit_entries
      repositories.flat_map do |repository|
        head = repository.head_sha
        next [] if head.blank?

        Rails.cache.fetch(["contribution_commits_v2", repository.id, head, user.email_address, first_day, today]) do
          repository.git.authored_by_since(head, user.email_address, since).map { [it.to_date, repository.name] }
        end
      end
    end

    def task_entries
      tasks = public_only ? Task.publicly_visible.where(user:) : user.tasks.published
      tasks.where(created_at: since..).pluck(:created_at, :title).map { |created_at_, title_| [created_at_.to_date, title_] }
    end

    def pull_request_entries
      pull_requests = PullRequest.where(user:)
      pull_requests = pull_requests.joins(:repository).where(repositories: { visibility: "public" }) if public_only
      pull_requests.where(created_at: since..).pluck(:created_at, :title).map { |created_at_, title_| [created_at_.to_date, title_] }
    end

    def repositories
      public_only ? user.repositories.visibility_public : user.repositories
    end

    def quartiles_of(values)
      positives = values.select(&:positive?).sort
      return [] if positives.empty?

      QUARTILES.map { positives[(positives.size * it).ceil - 1] }
    end
  end
end
