class Repository < ApplicationRecord
  SLUG_FORMAT = /\A[a-z0-9][a-z0-9._-]*\z/

  belongs_to :user
  belongs_to :license, optional: true

  enum :visibility, { private: "private", public: "public" }, default: :private, prefix: true

  normalizes :name, :description, with: ->(text_) { text_.strip }
  normalizes :slug, with: ->(slug_) { slug_.strip.downcase }

  before_validation :assign_slug, if: :will_save_change_to_name?

  validates :name, presence: true
  validates :default_branch, presence: true
  validates :description, length: { maximum: 350 }
  validate :license_is_selectable, if: :license_id_changed?
  validates :slug, presence: true, uniqueness: { scope: :user_id }, length: { maximum: 100 }, format: { with: SLUG_FORMAT }

  scope :active, -> { where(archived_at: nil) }
  scope :recently_pushed, -> { order(arel_table[:pushed_at].desc.nulls_last, updated_at: :desc) }
  scope :matching, ->(query_) { where("repositories.name ILIKE ?", "%#{sanitize_sql_like(query_)}%") }

  def last_activity_at
    pushed_at || updated_at
  end

  def touch_pushed
    update_column(:pushed_at, Time.current)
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

  def disk_size
    sha = head_sha or return
    Rails.cache.fetch(["repository_size", id, sha]) { git.size_bytes }
  end

  private

  def assign_slug
    self.slug = name.to_s.parameterize.first(100).delete_suffix("-")
  end

  def license_is_selectable
    errors.add(:license, :inclusion) if license && !License.selectable.exists?(license.id)
  end
end
