module Auth
  class RegistrationsController < ApplicationController
    allow_unauthenticated_access only: %i[new create]
    layout "auth"
    rate_limit to: 10, within: 3.minutes, only: :create, with: -> { redirect_to new_registration_path, alert: t("auth.rate_limited") }

    def new
      @user = User.new
    end

    def create
      @user = User.new(user_params)
      @user.language = Language.for_locale(I18n.locale) || Language.for_locale(I18n.default_locale)

      if @user.save
        start_new_session_for @user
        redirect_to after_authentication_url
      else
        flash.now[:alert] = @user.errors.full_messages.to_sentence
        render :new, status: :unprocessable_entity
      end
    end

    private

    def user_params
      params.expect(user: %i[username first_name last_name email_address password])
    end
  end
end
