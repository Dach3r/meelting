class PasswordsMailer < ApplicationMailer
  def reset(user)
    @user = user
    I18n.with_locale(user.language&.locale || I18n.locale) do
      mail to: user.email_address
    end
  end
end
