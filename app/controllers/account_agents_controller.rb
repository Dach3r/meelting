class AccountAgentsController < ApplicationController
  before_action :set_agent

  def create
    Current.user.with_lock do
      Current.user.account_agents.find_or_create_by!(agent: @agent)
    end
    redirect_to agent_path(@agent), notice: t("agents.activated"), status: :see_other
  end

  def destroy
    Current.user.with_lock do
      Current.user.account_agents.find_by(agent: @agent)&.destroy!
    end
    redirect_to agent_path(@agent), notice: t("agents.deactivated"), status: :see_other
  end

  private

  def set_agent
    @agent = Agent.find(params[:agent_id])
  end
end
