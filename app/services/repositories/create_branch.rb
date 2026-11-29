module Repositories
  # Creates a branch at the commit of an existing branch or tag. Never moves an existing branch.
  class CreateBranch
    Result = Data.define(:name, :error) do
      def success?
        error.nil?
      end
    end

    def self.call(repository, name:, from:)
      new(repository, name: name, from: from).call
    end

    def initialize(repository, name:, from:)
      @repository = repository
      @name = name.to_s.strip
      @from = from.to_s
    end

    def call
      git = repository.git
      return failure(:invalid) unless git.valid_branch_name?(name)
      return failure(:taken) if git.branch?(name)

      return failure(:missing_source) if from.start_with?(Repository::Git::SNAPSHOT_PREFIX)

      sha = repository.commit_for(from) or return failure(:missing_source)
      git.create_ref("refs/heads/#{name}", sha)
      Result.new(name, nil)
    rescue Repository::Git::Error
      failure(:taken)
    end

    private

    attr_reader :repository, :name, :from

    def failure(error)
      Result.new(name, error)
    end
  end
end
