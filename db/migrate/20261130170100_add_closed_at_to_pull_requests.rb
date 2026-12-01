class AddClosedAtToPullRequests < ActiveRecord::Migration[8.1]
  def change
    add_column :pull_requests, :closed_at, :datetime
  end
end
