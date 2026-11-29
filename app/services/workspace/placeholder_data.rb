module Workspace
  # Placeholder data for the navigation shell and the home, until issues, pull requests
  # and runs exist as models (Phases 2 and 3). Only reachable through ?preview in development.
  # Delete each part when its phase brings the real records.
  module PlaceholderData
    SCENARIOS = %i[inbox empty no_repositories].freeze

    ITEMS = [
      InboxItem.new(kind: :approve, title: :comments, repository: "meelting", agent: "claude-code", waiting_seconds: 12.minutes.to_i, target: :run),
      InboxItem.new(kind: :merge, title: :file_browser, repository: "meelting", agent: "claude-code", waiting_seconds: 2.hours.to_i, flag: :modifies_project, target: :pull_request),
      InboxItem.new(kind: :failed, title: :clone_tokens, repository: "meelting", agent: "claude-code", waiting_seconds: 5.hours.to_i, target: :run)
    ].freeze

    RUNS = [
      RunEntry.new(title: :merge_lock, last_event: "bin/rails test test/models/git/merge_test.rb", elapsed_seconds: 258)
    ].freeze

    REPOSITORIES = [
      RepositoryEntry.new(name: "meelting", slug: "meelting", username: nil, real: false),
      RepositoryEntry.new(name: "veta", slug: "veta", username: nil, real: false)
    ].freeze

    def self.items(scenario)
      scenario == :inbox ? ITEMS.sort_by { |item_| -item_.waiting_seconds }.map { |item_| localize_title(item_) } : []
    end

    def self.runs(scenario)
      scenario == :inbox ? RUNS.map { |run_| localize_title(run_) } : []
    end

    def self.localize_title(entry)
      entry.with(title: I18n.t("home.examples.#{entry.title}"))
    end
    private_class_method :localize_title

    def self.repositories
      REPOSITORIES
    end
  end
end
