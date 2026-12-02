class Task < ApplicationRecord
  include Labelable

  INITIAL_STATUSES = %w[to_do in_progress blocked completed].freeze
  STATUSES = (INITIAL_STATUSES + %w[canceled]).freeze
  PRIORITIES = %w[low medium high urgent].freeze

  belongs_to :user
  attr_readonly :user_id
  has_many :task_repositories, dependent: :destroy
  has_many :repositories, through: :task_repositories
  belongs_to :assignee, polymorphic: true, optional: true

  has_many :agent_runs, dependent: :destroy
  has_many :comments, class_name: "TaskComment", dependent: :destroy

  enum :status, STATUSES.index_with(&:itself), default: :to_do, validate: true
  enum :priority, PRIORITIES.index_with(&:itself), default: :medium, validate: true

  normalizes :title, with: ->(title_) { title_.strip }

  validates :title, presence: true, length: { maximum: 200 }
  validates :status, exclusion: { in: %w[canceled] }, on: :create

  validate :assignee_belongs_to_owner

  scope :ordered, -> { order(Arel.sql("CASE tasks.status WHEN 'to_do' THEN 0 WHEN 'in_progress' THEN 1 WHEN 'blocked' THEN 2 WHEN 'completed' THEN 3 ELSE 4 END"), Arel.sql("CASE tasks.priority WHEN 'urgent' THEN 0 WHEN 'high' THEN 1 WHEN 'medium' THEN 2 ELSE 3 END"), created_at: :desc) }

  scope :publicly_visible, -> {
    linked = TaskRepository.select(:task_id)
    inaccessible = TaskRepository.joins(:repository).where.not(repository: { visibility: "public", archived_at: nil }).select(:task_id)
    where(id: linked).where.not(id: inaccessible)
  }

  def self.filter(status: nil, priority: nil, assignee_id: nil, label_id: nil, q: nil)
    scope = all
    scope = scope.where("tasks.title ILIKE ?", "%#{sanitize_sql_like(q)}%") if q.present?
    scope = scope.where(status: status) if status.in?(STATUSES)
    scope = scope.where(priority: priority) if priority.in?(PRIORITIES)
    scope = scope.where(assignee_id: assignee_id) if assignee_id.present?
    scope = scope.joins(:labelings).where(labelings: { label_id: label_id }) if label_id.present?
    scope
  end

  private

  def assignee_belongs_to_owner
    return if assignee.nil? || user.nil?

    valid_assignee = case assignee
    when User then assignee == user
    when Agent then assignee.user == user
    else false
    end

    errors.add(:assignee, :invalid) unless valid_assignee
  end
end
