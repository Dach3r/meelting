class Label < ApplicationRecord
  has_many :task_labels, dependent: :destroy
  has_many :tasks, through: :task_labels

  normalizes :name, with: ->(name_) { name_.strip.downcase }

  validates :name, presence: true, length: { maximum: 40 }, uniqueness: { case_sensitive: false }
end
