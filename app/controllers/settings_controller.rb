class SettingsController < ApplicationController
  SECTIONS = %w[profile model_keys preferences].freeze

  layout "settings"

  before_action :load_settings, only: %i[show update]

  def show
  end

  def update
    if @user.update(profile_params)
      redirect_to settings_path(anchor: "profile"), notice: t(".updated"), status: :see_other
    else
      render :show, status: :unprocessable_entity
    end
  end

  private

  def load_settings
    @user = Current.user
    @section = SECTIONS.find { |section_| section_ == params[:section] } || "profile"
    @provider_credential = @user.provider_credentials.first if @section == "model_keys"
    @countries = Country.order(:name)
  end

  def profile_params
    params.expect(user: %i[first_name last_name bio country_id])
  end
end
