module Repositories
  # One page of the commits that touched a path (or the whole branch), newest first, with the
  # number of commits in total. Nil when the ref or the path does not exist.
  class ListCommits
    PER_PAGE = 30

    Result = Data.define(:ref, :path, :kind, :commits, :count, :authors, :page, :next_page) do
      def last_commit
        commits.first
      end

      def tree?
        kind == :tree
      end
    end

    def self.call(repository, ref:, path: nil, page: 1, per_page: PER_PAGE)
      new(repository, ref: ref, path: path, page: page, per_page: per_page).call
    end

    def initialize(repository, ref:, path:, page:, per_page:)
      @repository = repository
      @ref = ref
      @path = path.to_s.delete_prefix("/").delete_suffix("/")
      @page = [page.to_i, 1].max
      @per_page = per_page
    end

    def call
      sha = repository.commit_for(ref) or return
      kind = path.blank? ? :tree : git.object_type(sha, path)&.to_sym
      return unless kind.in?(%i[tree blob])

      commits = git.log(sha, limit: per_page + 1, skip: (page - 1) * per_page, file_path: path)
      count = Rails.cache.fetch(["repository_tree", repository.id, sha, :count, path]) { git.commit_count(sha, path) }
      shown = commits.first(per_page)

      Result.new(ref, path, kind, shown, count, ResolveAuthors.call(shown), page, (page + 1 if commits.size > per_page))
    end

    private

    attr_reader :repository, :ref, :path, :page, :per_page

    def git
      @git ||= repository.git
    end
  end
end
