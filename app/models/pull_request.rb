class PullRequest < ApplicationRecord
  include Labelable
  belongs_to :user
  belongs_to :repository

  has_many :comments, -> { order(:created_at, :id) }, class_name: "PullRequestComment", dependent: :destroy

  normalizes :title, :description, with: ->(text_) { text_.strip }

  validates :title, presence: true, length: { maximum: 255 }, except_on: :branch_check
  validates :source_branch, :target_branch, presence: true

  validate :branches_can_be_compared, on: %i[create branch_check]

  def comparison(merge_commit: nil)
    git = repository.git
    if merge_commit
      target, source = git.commit_parents(merge_commit)
      git.compare_commits(target: target, source: source)
    else
      git.compare_branches(target: target_branch, source: source_branch)
    end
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
