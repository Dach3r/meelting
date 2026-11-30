class TaskComment < ApplicationRecord
  belongs_to :task
  belongs_to :user

  normalizes :body, with: ->(body_) { body_.strip }

  validates :body, presence: true, length: { maximum: 10_000 }
end
