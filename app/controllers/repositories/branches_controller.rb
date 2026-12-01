module Repositories
  class BranchesController < ApplicationController
    include RepositoryScoped

    before_action :require_authentication, only: :create

    def index
      @repository = find_repository
      @branches = @repository.initialized? ? Repositories::ListRefs.call(@repository).reject(&:tag?) : []
      load_branch_details
    end

    def compare
      @repository = find_repository
      back_url = params[:back_url]
      @back_url = back_url if back_url.is_a?(String) && %r{\A/(?!/)[^\\\x00-\x20\x7f]*\z}.match?(back_url)

      if params[:source_branch].is_a?(String) && params[:target_branch].is_a?(String)
        return redirect_to helpers.repository_branch_comparison_path(@repository,
          source: params[:source_branch], target: params[:target_branch], back_url: @back_url)
      end

      @branches = @repository.initialized? ? @repository.git.refs.reject(&:tag?).map(&:name) : []
      @source, @target = comparison_pair
      return unless @source || @target

      unless @branches.include?(@source) && @branches.include?(@target)
        @comparison_error = :unknown_branch
        return
      end

      comparison = @repository.git.compare_branches(target: @target, source: @source)
      if comparison
        @diff = @repository.git.diff_between(comparison.base, comparison.source)
      else
        @comparison_error = :unrelated_branches
      end
    end

    def create
      @repository = find_owned_repository
      result = Repositories::CreateBranch.call(@repository, name: branch_params[:name], from: branch_params[:from])

      if result.success?
        redirect_to helpers.repository_branch_code_path(@repository, result.name), status: :see_other
      else
        message = t(".#{result.error}", name: result.name)
        respond_to do |format|
          format.turbo_stream { render turbo_stream: turbo_stream.update("branch_menu_error", message), status: :unprocessable_entity }
          format.html { redirect_to helpers.repository_code_path(@repository, ref: branch_params[:from]), alert: message }
        end
      end
    end

    private

    def comparison_pair
      pair = request.query_string.split("&").find { |entry| !entry.include?("=") }
      return [] unless pair

      pair.split("...", 2).map { |name| URI.decode_uri_component(name) }
    rescue ArgumentError
      []
    end

    def load_branch_details
      @authors = {}
      @branch_pull_requests = {}
      return if @branches.empty?

      @authors = Repositories::ResolveAuthors.call(@branches.flat_map { |branch_| [branch_.commit, *branch_.exclusive] })
      @branch_pull_requests = pull_requests_by_branch
    end

    def pull_requests_by_branch
      merged_ids = @repository.git.merged_pull_request_ids
      @repository.pull_requests.order(:created_at, :id).each.with_index(1).map do |pull_request, number|
        { pull_request: pull_request, number: number, status: pull_request.status(merged_ids) }
      end.reverse.group_by { |entry| entry.fetch(:pull_request).source_branch }
    end

    def find_owned_repository
      raise ActiveRecord::RecordNotFound unless params[:username] == Current.user.username

      Current.user.repositories.active.find_by!(slug: params[:repository_slug])
    end

    def branch_params
      params.expect(branch: %i[name from])
    end
  end
end
