class Label < ApplicationRecord
  belongs_to :repository

  has_many :labelings, dependent: :destroy

  scope :owned_by, ->(user) { joins(:repository).where(repositories: { user_id: user.id }) }

  normalizes :name, with: ->(name_) { name_.strip.downcase }

  validates :name, presence: true, length: { maximum: 40 },
    format: { with: /\A[a-z0-9]+(?:_[a-z0-9]+)*\z/ }, uniqueness: { scope: :repository_id, case_sensitive: false }
end
