class AddJobTitleToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :job_title, :string, if_not_exists: true
  end
end
