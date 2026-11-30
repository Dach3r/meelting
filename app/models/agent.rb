class Agent < ApplicationRecord
  belongs_to :user

  has_many :assigned_tasks, as: :assignee, class_name: "Task", dependent: :nullify

  normalizes :name, with: ->(name_) { name_.strip }

  validates :name, presence: true, length: { maximum: 80 }, uniqueness: { scope: :user_id, case_sensitive: false }
end
