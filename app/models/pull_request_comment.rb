class PullRequestComment < ApplicationRecord
  belongs_to :pull_request
  belongs_to :user

  normalizes :body, with: ->(body_) { body_.strip }

  validates :body, presence: true, length: { maximum: 10_000 }
end
