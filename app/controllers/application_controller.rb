class ApplicationController < ActionController::Base
  include Authentication
  include Previewable
  stale_when_importmap_changes

  prepend_around_action :with_locale

  private

  def with_locale(&action)
    resume_session
    account_locale = Current.user&.language&.locale
    cookie_locale = cookies[:locale].presence_in(Language::NAMES_BY_LOCALE.keys)
    write_locale_cookie(account_locale) if account_locale && account_locale != cookie_locale

    locale = account_locale || cookie_locale || I18n.default_locale
    request.env["meelting.locale"] = locale.to_s
    I18n.with_locale(locale) do
      Time.use_zone(Current.user&.time_zone, &action)
    end
  end

  def write_locale_cookie(locale)
    cookies.permanent[:locale] = { value: locale, httponly: true, same_site: :lax, secure: request.ssl? }
  end
end
