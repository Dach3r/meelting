class SettingsController < ApplicationController
  SECTIONS = %w[profile labels preferences].freeze

  layout "settings"

  before_action :load_settings, only: %i[show update]

  def show
  end

  def update
    if @user.update(settings_params)
      if @section == "preferences"
        redirect_to settings_section_path("preferences", anchor: "time_zone"), notice: t(".time_zone_updated"), status: :see_other
      else
        redirect_to settings_path(anchor: "profile"), flash: { profile_updated: t(".updated") }, status: :see_other
      end
    else
      render :show, status: :unprocessable_entity
    end
  end

  private

  def load_settings
    @user = Current.user
    @section = SECTIONS.find { |section_| section_ == params[:section] } || "profile"
    if @section == "preferences"
      @time_zones = TZInfo::Timezone.all_identifiers.sort
    elsif @section == "labels"
      @repositories = @user.repositories.active.order(:name)
      @labels = Label.owned_by(@user).includes(:repository).order("repositories.name", :name)
    else
      @countries = Country.order(:name)
    end
  end

  def settings_params
    attributes = @section == "preferences" ? %i[time_zone] : %i[first_name last_name job_title bio country_id profile_visibility]
    params.expect(user: attributes)
  end
end
