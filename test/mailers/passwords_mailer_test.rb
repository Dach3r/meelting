require "test_helper"

class PasswordsMailerTest < ActionMailer::TestCase
  test "reset uses the recipient's language in both formats" do
    user = users(:one)
    mail = I18n.with_locale(:en) { PasswordsMailer.reset(user).message }

    assert_equal "Restablece tu contraseña", mail.subject
    assert_equal [user.email_address], mail.to
    assert_match '<html lang="es">', mail.html_part.body.decoded
    assert_match "Usa este enlace para restablecer tu contraseña.", Nokogiri::HTML(mail.html_part.body.decoded).text
    assert_match "Usa el siguiente enlace para restablecer tu contraseña.", mail.text_part.body.decoded
    assert_match "/passwords/", mail.text_part.body.decoded
  end

  test "reset also supports English recipients" do
    user = users(:one)
    user.language = languages(:english)
    mail = I18n.with_locale(:es) { PasswordsMailer.reset(user).message }

    assert_equal "Reset your password", mail.subject
    assert_match '<html lang="en">', mail.html_part.body.decoded
  end
end
