module Contributions
  # A user's contributions per day over the last year, counted as GitHub does: commits authored on
  # each repository's default branch, tasks created and pull requests opened. Visitors only count
  # public repositories and tasks.
  class Calendar
    WEEKS = 53
    LEVELS = 4
    QUARTILES = [0.25, 0.5, 0.75].freeze

    Result = Data.define(:weeks, :today, :counts, :quartiles) do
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
      counts = Hash.new(0)
      (commit_dates + task_dates + pull_request_dates).each { counts[it] += 1 }
      Result.new(weeks:, today:, counts:, quartiles: quartiles_of(counts.values))
    end

    private

    attr_reader :user, :public_only, :today

    def first_day
      @first_day ||= (today - (WEEKS - 1).weeks).beginning_of_week(:sunday)
    end

    def since
      first_day.in_time_zone
    end

    def weeks
      Array.new(WEEKS) { |week_| Array.new(7) { |day_| first_day + (week_ * 7) + day_ } }
    end

    def commit_dates
      repositories.flat_map do |repository|
        head = repository.head_sha
        next [] if head.blank?

        Rails.cache.fetch(["contribution_commits", repository.id, head, user.email_address, first_day, today]) do
          repository.git.authored_by_since(head, user.email_address, since).map(&:to_date)
        end
      end
    end

    def task_dates
      tasks = public_only ? Task.publicly_visible.where(user:) : user.tasks.published
      tasks.where(created_at: since..).pluck(:created_at).map(&:to_date)
    end

    def pull_request_dates
      pull_requests = PullRequest.where(user:)
      pull_requests = pull_requests.joins(:repository).where(repositories: { visibility: "public" }) if public_only
      pull_requests.where(created_at: since..).pluck(:created_at).map(&:to_date)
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
