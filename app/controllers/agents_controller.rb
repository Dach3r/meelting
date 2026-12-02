class AgentsController < ApplicationController
  before_action :load_catalog

  def index
  end

  def show
    @agent = Agent.find(params[:id])
    @instructions_html = Commonmarker.to_html(@agent.instructions, plugins: { syntax_highlighter: nil })
    render :index
  end

  private

  def load_catalog
    @agents = Agent.order(:name)
    @active_agent_ids = Current.user.account_agents.pluck(:agent_id)
  end
end
