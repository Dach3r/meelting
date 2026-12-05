module Repositories
  class TreeNodesController < ApplicationController
    include RepositoryScoped

    def index
      repository = find_repository
      ref = requested_ref(repository)
      nodes = Repositories::ListFileTree.call(repository, ref: ref, dir: params[:dir].to_s)
      raise ActiveRecord::RecordNotFound if nodes.empty?

      render Molecules::TreeNode::Component.with_collection(nodes, repository: repository, ref: ref, edit_files: params[:edit_files].present?), layout: false
    end
  end
end
