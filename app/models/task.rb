class Task < ApplicationRecord
  include Labelable

  WIZARD_STEPS = %i[repositories details classification assignee].freeze
  WIZARD_FIELDS = [:title, :description, :status, :priority, :assignee, repository_ids: [], label_ids: []].freeze

  INITIAL_STATUSES = %w[to_do in_progress blocked completed].freeze
  STATUSES = (INITIAL_STATUSES + %w[canceled]).freeze
  PRIORITIES = %w[low medium high urgent].freeze

  belongs_to :user
  belongs_to :assignee, polymorphic: true, optional: true

  has_many :task_repositories, dependent: :destroy
  has_many :repositories, through: :task_repositories
  has_many :agent_runs, dependent: :destroy
  has_many :task_agents, dependent: :destroy
  has_many :account_agents, through: :task_agents
  has_many :agents, through: :account_agents
  has_many :comments, -> { order(:created_at, :id) }, class_name: "TaskComment", dependent: :destroy

  enum :status, (STATUSES + %w[created]).index_with(&:itself), default: :to_do, validate: true
  enum :priority, PRIORITIES.index_with(&:itself), default: :medium, validate: true

  normalizes :title, with: ->(title_) { title_.strip }

  after_update_commit -> { broadcast_refresh_to(self) }

  attr_readonly :user_id

  validates :title, presence: true, unless: :created?
  validates :title, length: { maximum: 200 }
  validates :wizard_step, inclusion: { in: WIZARD_STEPS.map(&:to_s) }, if: :created?
  validates :wizard_status, inclusion: { in: INITIAL_STATUSES }, if: :created?
  validates :status, exclusion: { in: %w[canceled] }, on: :create

  validate :assignee_belongs_to_owner

  scope :published, -> { where.not(status: :created) }

  scope :ordered, -> { order(Arel.sql("CASE tasks.status WHEN 'to_do' THEN 0 WHEN 'in_progress' THEN 1 WHEN 'blocked' THEN 2 WHEN 'completed' THEN 3 ELSE 4 END"), Arel.sql("CASE tasks.priority WHEN 'urgent' THEN 0 WHEN 'high' THEN 1 WHEN 'medium' THEN 2 ELSE 3 END"), created_at: :desc) }

  scope :publicly_visible, -> {
    linked = TaskRepository.select(:task_id)
    inaccessible = TaskRepository.joins(:repository).where.not(repository: { visibility: "public", archived_at: nil }).select(:task_id)
    published.where(id: linked).where.not(id: inaccessible)
  }

  def self.filter(status: nil, priority: nil, assignee_id: nil, label_ids: [], q: nil)
    scope = all
    scope = scope.where("tasks.title ILIKE ?", "%#{sanitize_sql_like(q)}%") if q.present?
    scope = scope.where(status: status) if status.in?(STATUSES)
    scope = scope.where(priority: priority) if priority.in?(PRIORITIES)
    scope = scope.where(assignee_id: assignee_id) if assignee_id.present?
    ids = Array(label_ids).compact_blank
    scope = scope.where(id: Labeling.where(labelable_type: name, label_id: ids).select(:labelable_id)) if ids.any?
    scope
  end

  def self.assignee_status_counts
    published.where.not(assignee_id: nil).group(:assignee_type, :assignee_id, :status).count
  end

  def wizard_step_position
    WIZARD_STEPS.index(wizard_step&.to_sym)
  end

  def wizard_next_step
    index = wizard_step_position
    WIZARD_STEPS[index + 1] if index
  end

  def assign_labels(ids)
    ids = Array(ids).compact_blank.uniq
    selected = Label.linked_to(repository_ids).where(id: ids).to_a
    if selected.length != ids.length
      errors.add(:labels, :invalid)
      return false
    end

    self.labels = selected
    true
  end

  def assign_assignee(value)
    value = value.to_s
    kind, id = value.split(":", 2)
    candidate = user if kind == "User" && id == user_id.to_s
    if value.present? && candidate.nil?
      errors.add(:assignee, :invalid)
      return false
    end

    update(assignee: candidate)
  end

  def selectable_labels
    Label.linked_to(repository_ids).includes(:repositories).order(:name)
  end

  def save_wizard(values, step:, revision:, publish:)
    saved = false
    with_lock do
      raise ActiveRecord::RecordNotFound unless created?
      return true if !publish && revision <= wizard_revision
      if publish && revision < wizard_revision
        errors.add(:base, I18n.t("tasks.drafts.changed"))
        raise ActiveRecord::Rollback
      end

      assign_attributes(values.slice(:title, :description, :priority))
      self.wizard_step = step.to_s
      self.wizard_status = values[:status]
      self.wizard_revision = [revision, wizard_revision].max

      unless wizard_status.in?(INITIAL_STATUSES)
        errors.add(:status, :invalid)
        raise ActiveRecord::Rollback
      end

      selections = assign_wizard_selections(values)
      if publish
        self.status = wizard_status
        self.wizard_step = nil
        self.wizard_status = nil
      end
      unless selections && save
        if publish
          self.status = :created
          self.wizard_step = step.to_s
          self.wizard_status = values[:status]
        end
        raise ActiveRecord::Rollback
      end

      saved = true
    end
    saved
  end

  private

  def assign_wizard_selections(values)
    ids = Array(values[:repository_ids]).compact_blank.uniq
    repositories = user.repositories.active.where(id: ids).to_a
    if repositories.length != ids.length
      errors.add(:repositories, :invalid)
      return false
    end

    label_ids = Array(values[:label_ids]).compact_blank.uniq
    labels = Label.linked_to(ids).where(id: label_ids).to_a
    if labels.length != label_ids.length
      errors.add(:labels, :invalid)
      return false
    end

    value = values[:assignee].to_s
    kind, id = value.split(":", 2)
    self.assignee = case kind
    when "User" then user if id == user_id
    end
    if value.present? && assignee.nil?
      errors.add(:assignee, :invalid)
      return false
    end
    self.repositories = repositories
    self.labels = labels
    true
  end


  def assignee_belongs_to_owner
    return if assignee.nil? || user.nil?

    errors.add(:assignee, :invalid) unless assignee == user
  end
end
