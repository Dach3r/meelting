class LabelRepository < ApplicationRecord
  belongs_to :label
  belongs_to :repository

  validates :repository_id, uniqueness: { scope: :label_id }
  validate :repository_belongs_to_label_owner

  private

  def repository_belongs_to_label_owner
    errors.add(:repository, :invalid) if repository && label && repository.user_id != label.user_id
  end
end
