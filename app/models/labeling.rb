class Labeling < ApplicationRecord
  belongs_to :label
  belongs_to :labelable, polymorphic: true

  validates :label_id, uniqueness: { scope: %i[labelable_type labelable_id] }
  validate :label_belongs_to_labelable_repository

  private

  def label_belongs_to_labelable_repository
    return unless labelable.respond_to?(:repository) && labelable.repository_id.present?
    errors.add(:label, :invalid) unless label.label_repositories.exists?(repository_id: labelable.repository_id)
  end
end
