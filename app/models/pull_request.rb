class PullRequest < ApplicationRecord
  Comparison = Data.define(:base, :target, :source)

  belongs_to :user
  belongs_to :repository

  has_many :comments, -> { order(:created_at, :id) }, class_name: "PullRequestComment", dependent: :destroy

  normalizes :title, :description, with: ->(text_) { text_.strip }

  validates :title, presence: true, length: { maximum: 255 }, except_on: :branch_check
  validates :source_branch, :target_branch, presence: true

  validate :branches_can_be_compared, on: %i[create branch_check]

  def comparison(merge_commit: nil)
    git = repository.git
    target, source = if merge_commit
      git.commit_parents(merge_commit)
    else
      [git.branch_commit(target_branch), git.branch_commit(source_branch)]
    end
    base = git.merge_base(target, source) if target && source
    Comparison.new(base, target, source) if base
  end

  def status(merged_ids)
    if merged_ids.include?(id)
      :merged
    elsif closed_at?
      :closed
    else
      :open
    end
  end

  private

  def branches_can_be_compared
    return if errors[:source_branch].any? || errors[:target_branch].any?
    return if source_branch != target_branch && (range = comparison) && range.base != range.source

    errors.add(:source_branch, :invalid_comparison)
  end
end
