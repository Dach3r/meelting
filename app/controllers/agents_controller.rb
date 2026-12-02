class AgentsController < ApplicationController
  def index
    @agents = Agent.order(:name)
    @active_agent_ids = Current.user.account_agents.pluck(:agent_id)
  end

  def show
    @agent = Agent.find(params[:id])
    @instructions_html = Commonmarker.to_html(@agent.instructions, plugins: { syntax_highlighter: nil })
  end
end
