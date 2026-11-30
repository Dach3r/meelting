require "test_helper"
require "open3"

class SshKeysControllerTest < ActionDispatch::IntegrationTest
  test "opens the new key form from the list" do
    sign_in_as users(:one)
    get ssh_keys_path
    assert_response :success
    assert_select "header a[href=?]", "/ssh_keys/new", "Nueva clave SSH"
    assert_select "form[action='/ssh_keys']", count: 0

    get new_ssh_key_path
    assert_response :success
    assert_select "form[action='/ssh_keys'][method='post'] textarea[name='ssh_key[public_key]']"
    assert_select "a[href=?]", ssh_keys_path, "Cancelar"
  end

  test "manages keys through the signed-in account" do
    sign_in_as users(:one)
    Dir.mktmpdir do |dir|
      path = File.join(dir, "key")
      assert system("ssh-keygen", "-q", "-t", "ed25519", "-N", "", "-f", path)
      key = File.read(path + ".pub")

      assert_difference("SshKey.count") do
        post ssh_keys_path, params: { ssh_key: { name: "Laptop", public_key: key } }
      end
      assert_redirected_to ssh_keys_path

      saved = users(:one).ssh_keys.sole
      get ssh_keys_path
      assert_select "h1", "Claves SSH"
      assert_select "li", /Laptop/
      assert_select "code", saved.fingerprint

      sign_in_as users(:two)
      get ssh_keys_path
      assert_select "code", text: saved.fingerprint, count: 0

      assert_no_difference("SshKey.count") do
        post ssh_keys_path, params: { ssh_key: { name: "Duplicate", public_key: key } }
      end
      assert_response :unprocessable_entity
      assert_select "#error_explanation", /ya está registrada/

      delete ssh_key_path(saved)
      assert_response :not_found
      assert SshKey.exists?(saved.id)

      sign_in_as users(:one)
      assert_difference("SshKey.count", -1) { delete ssh_key_path(saved) }
      assert_redirected_to ssh_keys_path
    end
  end

  test "rejects missing, private, and malformed keys" do
    sign_in_as users(:one)
    ["", "-----BEGIN OPENSSH PRIVATE KEY-----", "ssh-ed25519 Zm9v"].each do |key|
      assert_no_difference("SshKey.count") do
        post ssh_keys_path, params: { ssh_key: { name: "Invalid", public_key: key } }
      end
      assert_response :unprocessable_entity
      assert_select "#error_explanation", /debe ser una clave pública/
      assert_select "textarea", { text: /PRIVATE KEY/, count: 0 }
    end
  end

  test "requires authentication" do
    get ssh_keys_path
    assert_redirected_to new_session_path
  end
end
