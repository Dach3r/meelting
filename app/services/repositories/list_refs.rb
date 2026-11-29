module Repositories
  # Branches and tags for the branch menu, each with its last commit. Branches also carry how far
  # they are ahead of and behind the default branch, their first commits missing from it and their
  # daily commits over the last 30 days, cached by SHA so a push invalidates them.
  # Order: default branch, other branches by recency, then tags by recency.
  class ListRefs
    ACTIVITY_DAYS = 30
    EXCLUSIVE_LIMIT = 3
    RECENCIES = %i[week month inactive].freeze

    Activity = Data.define(:days, :authors) do
      def total
        days.sum
      end
    end

    Ref = Data.define(:name, :kind, :commit, :ahead, :behind, :default, :exclusive, :activity) do
      def tag?
        kind == :tag
      end

      def compared?
        !tag? && !default
      end

      def recency
        if commit.authored_at >= 7.days.ago then :week
        elsif commit.authored_at >= ACTIVITY_DAYS.days.ago then :month
        else :inactive
        end
      end
    end

    def self.call(repository)
      new(repository).call
    end

    def initialize(repository)
      @repository = repository
    end

    def call
      base = repository.head_sha
      refs = git.refs.map do |ref_|
        default = !ref_.tag? && ref_.name == repository.default_branch
        ahead, behind = divergence(base, ref_, default)
        Ref.new(ref_.name, ref_.kind, ref_.commit, ahead, behind, default, exclusive(base, ref_, ahead), activity(ref_))
      end
      tags, branches = refs.partition(&:tag?)
      branches.sort_by { |ref_| [ref_.default ? 0 : 1, -ref_.commit.authored_at.to_i, ref_.name] } +
        tags.sort_by { |ref_| [-ref_.commit.authored_at.to_i, ref_.name] }
    end

    private

    attr_reader :repository

    def git
      @git ||= repository.git
    end

    def divergence(base, ref, default)
      return [0, 0] if ref.tag? || default || base.nil? || ref.commit.sha == base

      Rails.cache.fetch(["repository_divergence", repository.id, base, ref.commit.sha]) { git.ahead_behind(base, ref.commit.sha) }
    end

    def exclusive(base, ref, ahead)
      return [] unless ahead.positive?

      Rails.cache.fetch(["repository_exclusive", repository.id, base, ref.commit.sha]) do
        git.log("#{base}..#{ref.commit.sha}", limit: EXCLUSIVE_LIMIT)
      end
    end

    def activity(ref)
      return if ref.tag?

      today = Time.zone.today
      entries = Rails.cache.fetch(["repository_activity", repository.id, ref.commit.sha, today]) do
        git.authored_since(ref.commit.sha, (today - (ACTIVITY_DAYS - 1)).beginning_of_day)
      end
      days = Array.new(ACTIVITY_DAYS, 0)
      entries.each do |time_, _|
        index_ = ACTIVITY_DAYS - 1 - (today - time_.to_date).to_i
        days[index_] += 1 if index_.between?(0, ACTIVITY_DAYS - 1)
      end
      Activity.new(days, entries.map(&:last).uniq)
    end
  end
end
