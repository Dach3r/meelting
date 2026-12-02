class ProviderCredentialsController < ApplicationController
  layout "settings"

  before_action :set_settings_section, only: %i[index new create]
  before_action :set_back_url

  rate_limit to: 10, within: 3.minutes, only: :create, with: -> { redirect_to provider_credentials_path(back_url: @back_url), alert: t("provider_credentials.create.rate_limited"), status: :see_other }

  def index
    flash.keep if turbo_frame_request_id == "provider_credential_modal"
    @provider_credentials = Current.user.provider_credentials.index_by(&:provider)
  end

  def new
    provider = params[:provider]
    return head :not_found unless ProviderCredential.providers.key?(provider)

    @provider_credential = Current.user.provider_credentials.find_or_initialize_by(provider: provider)
  end

  def create
    attributes = provider_credential_params
    provider = attributes.fetch(:provider, "deepseek")
    return head :unprocessable_entity unless ProviderCredential.providers.key?(provider)

    @provider_credential = Current.user.provider_credentials.find_or_initialize_by(provider: provider)
    @provider_credential.api_key = attributes[:api_key]

    if ProviderCredentials::Save.call(@provider_credential)
      destination = turbo_frame_request? ? provider_credentials_path(back_url: @back_url) : (@back_url || provider_credentials_path)
      redirect_to destination, notice: t(".#{@provider_credential.status}"), status: :see_other
    else
      render :new, formats: [:html], status: :unprocessable_entity
    end
  end

  def destroy
    Current.user.provider_credentials.find(params[:id]).destroy!
    redirect_to provider_credentials_path(back_url: @back_url), notice: t(".destroyed"), status: :see_other
  end

  private

  def set_back_url
    path = params[:back_url]
    @back_url = path if path.is_a?(String) && %r{\A/(?!/)[^\\\x00-\x20\x7f]*\z}.match?(path)
  end

  def set_settings_section
    @section = "model_keys"
  end

  def provider_credential_params
    params.expect(provider_credential: %i[provider api_key])
  end
end
