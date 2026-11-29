class LocalesController < ApplicationController
  allow_unauthenticated_access

  def update
    language = Language.for_locale(params.expect(:locale))
    return head :unprocessable_entity unless language

    Current.user&.update!(language: language)
    write_locale_cookie(language.locale)
    redirect_back_or_to(Current.user ? settings_path : root_path, allow_other_host: false, status: :see_other)
  end
end
