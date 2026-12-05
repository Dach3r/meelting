class Repository < ApplicationRecord
  SLUG_FORMAT = /\A[a-z0-9][a-z0-9._-]*\z/
  DEFAULT_LABEL_NAMES = %w[bug wip tech_debt code_review sprint qa_review deploy].freeze

  belongs_to :user
  belongs_to :license, optional: true

  has_many :task_repositories, dependent: :destroy
  has_many :tasks, through: :task_repositories
  has_many :pull_requests, dependent: :destroy
  has_many :labels, dependent: :destroy

  after_create :create_default_labels

  enum :visibility, { private: "private", public: "public" }, default: :private, prefix: true

  normalizes :name, :description, with: ->(text_) { text_.strip }
  normalizes :slug, with: ->(slug_) { slug_.strip.downcase }

  before_validation :assign_slug, if: :will_save_change_to_name?

  validates :name, presence: true
  validates :default_branch, presence: true
  validates :description, length: { maximum: 350 }
  validates :slug, presence: true, uniqueness: { scope: :user_id }, length: { maximum: 100 }, format: { with: SLUG_FORMAT }

  validate :license_is_selectable, if: :license_id_changed?

  scope :active, -> { where(archived_at: nil) }
  scope :recently_pushed, -> { order(arel_table[:pushed_at].desc.nulls_last, updated_at: :desc) }
  scope :matching, ->(query_) { where("repositories.name ILIKE ?", "%#{sanitize_sql_like(query_)}%") }

  def last_activity_at
    pushed_at || updated_at
  end

  def record_push
    bare_repository = git
    reload
    attributes = { pushed_at: Time.current }
    unless bare_repository.branch?(default_branch)
      branch = bare_repository.first_branch_name
      if branch
        bare_repository.point_head_to_branch(branch)
        attributes[:default_branch] = branch
      end
    end
    update_columns(attributes)
  end

  def destroy_if_empty
    FileUtils.mkdir_p(git_path.dirname)
    git.with_lock do
      reload
      return false unless deletable?

      destroy!
      FileUtils.rm_rf(git_path)
      true
    end
  end

  def deletable?
    !pushed? && !(git_path.directory? && git.has_refs?)
  end

  def pushed?
    pushed_at.present?
  end

  def git_path
    Rails.configuration.x.git_root.join("#{id}.git")
  end

  def git
    Repository::Git.new(git_path)
  end

  def head_sha
    commit_for(default_branch)
  end

  def commit_for(branch)
    git.resolve(branch) if git_path.directory? && branch.present?
  end

  def initialized?
    head_sha.present?
  end

  # Only the owner can write until repositories have collaborators.
  def writable_by?(viewer)
    viewer.present? && viewer == user
  end

  private

  def create_default_labels
    DEFAULT_LABEL_NAMES.each { |label_name| labels.create!(name: label_name) }
  end

  def assign_slug
    self.slug = name.to_s.parameterize.first(100).delete_suffix("-")
  end

  def license_is_selectable
    errors.add(:license, :inclusion) if license && !License.selectable.exists?(license.id)
  end
end
