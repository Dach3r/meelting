class Label < ApplicationRecord
  belongs_to :user

  has_many :label_repositories, dependent: :destroy
  has_many :repositories, through: :label_repositories
  has_many :labelings, dependent: :destroy

  normalizes :name, with: ->(name_) { name_.strip.downcase }

  validates :name, presence: true, length: { maximum: 40 },
    format: { with: /\A[a-z0-9]+(?:_[a-z0-9]+)*\z/ }, uniqueness: { scope: :user_id, case_sensitive: false }

  scope :linked_to, ->(repositories) { where(id: LabelRepository.where(repository: repositories).select(:label_id)) }
end
