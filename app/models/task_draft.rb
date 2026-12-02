class TaskDraft < ApplicationRecord
  STEPS = %i[repositories details classification assignee].freeze

  belongs_to :user

  enum :status, %w[created submitted].index_with(&:itself), validate: true

  def self.fields
    [:title, :description, :status, :priority, :assignee, repository_ids: [], label_ids: []]
  end

  def store(revision:, step:, next_step:, values:)
    with_lock do
      update!(revision: revision, status: :created, step: step, next_step: next_step, values: values) if revision > self.revision
    end
  end

  def clear_through(revision)
    with_lock do
      update!(revision: revision, status: :submitted, step: STEPS.first, next_step: STEPS.second, values: {}) if revision >= self.revision
    end
  end
end
