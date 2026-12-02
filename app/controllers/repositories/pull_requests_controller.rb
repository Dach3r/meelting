module Repositories
  class PullRequestsController < ApplicationController
    include RepositoryScoped

    FILTERS = %w[open merged closed].freeze

    before_action :set_repository
    before_action :require_repository_access
    before_action :require_repository_owner, only: %i[new create branch_check close]
    before_action :require_initialized_repository, except: %i[show commits changes close]
    before_action :load_branches, only: %i[new create]
    before_action :load_comparison, only: %i[show commits changes]
    before_action :load_pull_request_list, only: %i[index show commits changes]

    def index
    end

    def show
      check_merge(@comparison) if repository_owner? && !@merge_commit && !@pull_request.closed_at?
      if @merge_commit
        @revert_commit = @repository.git.pull_request_revert_commit(@pull_request.id)
        @revert_available = !@revert_commit && repository_owner? && RevertMerge.available?(@repository,
          merge: @merge_commit, branch: @pull_request.target_branch, user: Current.user, pull_request: @pull_request)
      end
      @comments = @pull_request.comments.includes(:user).to_a
      @participants = ([@pull_request.user] + @comments.map(&:user)).uniq
      @comments_count = @comments.size
    end

    def commits
      @comments_count = @pull_request.comments.count
      last_page = [@commits_count.ceildiv(ListCommits::PER_PAGE), 1].max
      @commit_page = params[:page].to_i.clamp(1, last_page)
      @commits = if @commit_range
        @repository.git.log(@commit_range, limit: ListCommits::PER_PAGE, skip: (@commit_page - 1) * ListCommits::PER_PAGE)
      else
        []
      end
      @commit_authors = ResolveAuthors.call(@commits)
      @more_commits = @commit_page < last_page
    end

    def changes
      @comments_count = @pull_request.comments.count
    end

    def close
      pull_request = @repository.pull_requests.find(params[:id])
      flash_message = @repository.git.with_lock do
        if @repository.git.pull_request_merge_commit(pull_request.id)
          { alert: t("pull_requests.merge_results.already_merged") }
        else
          pull_request.reload
          pull_request.update!(closed_at: Time.current) unless pull_request.closed_at?
          { notice: t("pull_requests.closed") }
        end
      end

      redirect_to repository_pull_request_path(@repository.user.username, @repository.slug, pull_request),
        status: :see_other, flash: flash_message
    end

    def new
      diff = params[:diff]
      source, target = diff.split("...", 2) if diff.is_a?(String)
      @pull_request = @repository.pull_requests.new(source_branch: source, target_branch: target)
      check_branches(preview: true)
    end

    def branch_check
      @pull_request = @repository.pull_requests.new(params.permit(:source_branch, :target_branch))
      check_branches
    end

    def create
      @pull_request = @repository.pull_requests.new(pull_request_params.merge(user: Current.user))
      if @repository.git.with_lock { @pull_request.save }
        redirect_to repository_pull_request_path(@repository.user.username, @repository.slug, @pull_request), status: :see_other
      else
        check_branches(validate: false)
        render :new, status: :unprocessable_entity
      end
    end

    private

    def load_pull_request_list
      @merged_ids = @repository.git.merged_pull_request_ids
      @pull_requests = @repository.pull_requests.order(created_at: :desc, id: :desc).to_a
      @pull_request_numbers = @pull_requests.reverse_each.with_index(1).to_h { |pull_request, number| [pull_request.id, number] }
      @search = params[:q].to_s.strip.presence
      candidates = @pull_requests
      if @search
        query = @search.downcase
        candidates = candidates.select { |pull_request| pull_request.title.downcase.include?(query) }
      end
      counts = candidates.map { |pull_request| pull_request.status(@merged_ids) }.tally
      @filter_counts = { "all" => candidates.size }.merge(FILTERS.index_with { |filter| counts.fetch(filter.to_sym, 0) })
      @filter = params[:status].presence_in(FILTERS)
      @list_params = { status: @filter, q: @search }.compact
      @filtered_pull_requests = if @filter
        candidates.select { |pull_request| pull_request.status(@merged_ids) == @filter.to_sym }
      else
        candidates
      end
    end

    def check_branches(preview: false, validate: true)
      return unless @pull_request.source_branch.present? && @pull_request.target_branch.present?
      @pull_request.valid?(:branch_check) if validate
      return if @pull_request.errors[:source_branch].any? || @pull_request.errors[:target_branch].any?

      comparison = @pull_request.comparison
      return unless comparison && comparison.base != comparison.source

      @checked = true
      check_merge(comparison)
      @preview_diff = @repository.git.diff_between(comparison.base, comparison.source) if preview
    end

    def check_merge(comparison)
      return unless comparison && comparison.base != comparison.source

      @merge_issue = :conflict unless @repository.git.merge_tree(comparison.target, comparison.source)
    rescue Repository::Git::Error
      @merge_issue = :failed
    end

    def set_repository
      @repository = find_repository
    end

    def require_repository_access
      raise ActiveRecord::RecordNotFound unless repository_owner? || @repository.visibility_public?
    end

    def require_repository_owner
      raise ActiveRecord::RecordNotFound unless repository_owner?
    end

    def require_initialized_repository
      redirect_to repository_path(@repository.user.username, @repository.slug) unless @repository.initialized?
    end

    def load_branches
      @branches = @repository.git.refs.reject(&:tag?).map(&:name)
    end

    def load_comparison
      @pull_request = @repository.pull_requests.find(params[:id])
      @merge_commit = @repository.git.pull_request_merge_commit(@pull_request.id)
      @comparison = @pull_request.comparison(merge_commit: @merge_commit)
      @commits_count = 0
      return unless @comparison

      @commit_range = "#{@comparison.target}..#{@comparison.source}"
      @commits_count = @repository.git.commit_count(@commit_range)
      @diff = @repository.git.diff_between(@comparison.base, @comparison.source)
    end

    def pull_request_params
      params.expect(pull_request: %i[title description source_branch target_branch])
    end
  end
end
