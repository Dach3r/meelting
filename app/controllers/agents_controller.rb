class AgentsController < ApplicationController
  def index
    @agents = Current.user.agents.order(:name)
  end

  def new
    @agent = Current.user.agents.new
  end

  def create
    @agent = Current.user.agents.new(agent_params)
    if @agent.save
      redirect_to agents_path, notice: t("agents.created")
    else
      render :new, status: :unprocessable_entity
    end
  end

  def destroy
    Current.user.agents.find(params[:id]).destroy!
    redirect_to agents_path, notice: t("agents.deleted"), status: :see_other
  end

  private

  def agent_params
    params.expect(agent: [:name])
  end
end
