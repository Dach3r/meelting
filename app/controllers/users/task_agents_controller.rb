module Users
  class TaskAgentsController < ApplicationController
    include TaskOwnerScoped
    include TaskListing

    before_action :require_task_owner

    def index
      @task = find_task(params[:user_task_id])
      @selected_task = @task
      load_task_list
      @account_agents = @owner.account_agents.joins(:agent).includes(:agent).order("agents.name")
      @selected_account_agent_ids = @task.account_agent_ids
    end
  end
end
