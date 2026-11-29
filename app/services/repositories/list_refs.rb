module Repositories
  # Branches and tags for the branch menu, each with its last commit. Branches also carry how far
  # they are ahead of and behind the default branch, cached by both SHAs so a push invalidates it.
  # Order: default branch, other branches by recency, then tags by recency.
  class ListRefs
    Ref = Data.define(:name, :kind, :commit, :ahead, :behind, :default) do
      def tag?
        kind == :tag
      end

      def compared?
        !tag? && !default
      end
    end

    def self.call(repository)
      new(repository).call
    end

    def initialize(repository)
      @repository = repository
    end

    def call
      base = repository.head_sha
      refs = git.refs.map do |ref_|
        default = !ref_.tag? && ref_.name == repository.default_branch
        Ref.new(ref_.name, ref_.kind, ref_.commit, *divergence(base, ref_, default), default)
      end
      tags, branches = refs.partition(&:tag?)
      branches.sort_by { |ref_| [ref_.default ? 0 : 1, -ref_.commit.authored_at.to_i, ref_.name] } +
        tags.sort_by { |ref_| [-ref_.commit.authored_at.to_i, ref_.name] }
    end

    private

    attr_reader :repository

    def git
      @git ||= repository.git
    end

    def divergence(base, ref, default)
      return [0, 0] if ref.tag? || default || base.nil? || ref.commit.sha == base

      Rails.cache.fetch(["repository_divergence", repository.id, base, ref.commit.sha]) { git.ahead_behind(base, ref.commit.sha) }
    end
  end
end
