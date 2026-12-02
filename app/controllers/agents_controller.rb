class AgentsController < ApplicationController
  def index
    @agents = Agent.order(:name)
    @active_agent_ids = Current.user.account_agents.pluck(:agent_id)
  end
end
