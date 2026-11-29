module Repositories
  # Display name for each commit author email: the username of the account with that email,
  # else the name recorded in the commit.
  class ResolveAuthors
    def self.call(commits)
      users = User.where(email_address: commits.map(&:author_email).uniq).index_by(&:email_address)
      commits.to_h { |commit_| [commit_.author_email, users[commit_.author_email]&.username || commit_.author_name] }
    end
  end
end
