require "test_helper"

class ProviderCredentialsControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:one) }

  test "requires authentication" do
    sign_out
    get new_provider_credential_path

    assert_redirected_to new_session_path
  end

  test "visiting provider credentials opens model keys settings" do
    get provider_credentials_path

    assert_response :success
    assert_select "#model_keys"
    assert_select "main nav a[aria-current=page][href=?]", provider_credentials_path
  end

  test "new returns not found without a supported provider" do
    [nil, "", "unsupported", ["openai"]].each do |provider|
      get new_provider_credential_path(provider: provider)

      assert_response :not_found
      assert_empty response.body
    end
  end

  test "frame submission keeps the form on rejection and refreshes the list on success" do
    headers = { "Turbo-Frame" => "provider_credential_modal" }
    get new_provider_credential_path(provider: "openai"), headers: headers

    assert_response :success
    assert_select "turbo-frame#provider_credential_modal dialog[data-controller=dialog] input[type=password]"

    headers["Accept"] = "text/vnd.turbo-stream.html, text/html"
    params = { provider_credential: { provider: "openai", api_key: "sk-test" } }
    with_provider_response(401) { post provider_credentials_path, params: params, headers: headers }

    assert_response :unprocessable_entity
    assert_select "turbo-frame#provider_credential_modal dialog #error_explanation"
    assert_select 'input[type=password][value="sk-test"]', count: 0

    with_provider_response(200) { post provider_credentials_path, params: params, headers: headers }

    assert_response :see_other
    follow_redirect!(headers: headers)
    assert_select 'meta[name="turbo-visit-control"][content="reload"]'
    get provider_credentials_path
    assert_select "#notice", /Clave de API verificada/
    assert_select "#provider_openai", /Verificada/
  end

  test "returns to a local task URL after saving and rejects external destinations" do
    back_url = new_user_task_path("ada", repository: "meelting")
    get new_provider_credential_path(provider: "deepseek", back_url: back_url)
    assert_select "input[name=back_url][value=?]", back_url
    assert_select "a[href=?]", back_url

    with_provider_response(200) do
      post provider_credentials_path, params: { back_url: back_url, provider_credential: { api_key: "sk-good" } }
      assert_redirected_to back_url

      post provider_credentials_path, params: { back_url: "//example.org", provider_credential: { api_key: "sk-good" } }
      assert_redirected_to provider_credentials_path
    end
  end

  test "lets the user choose a provider and keeps the task return link after saving" do
    back_url = new_user_task_path("ada")
    get provider_credentials_path(back_url: back_url)
    assert_select "#model_keys a[href=?]", back_url, text: "Volver" do
      assert_select "svg[aria-hidden=true]"
    end
    assert_select "#provider_openai a[href=?]", new_provider_credential_path(provider: "openai", back_url: back_url)
    assert_select "#provider_deepseek a[href=?]", new_provider_credential_path(provider: "deepseek", back_url: back_url)

    with_provider_response(200) do
      post provider_credentials_path, params: { back_url: back_url, provider_credential: { provider: "openai", api_key: "sk-good" } },
        headers: { "Turbo-Frame" => "provider_credential_modal" }
    end
    assert_redirected_to provider_credentials_path(back_url: back_url)
    follow_redirect!
    assert_select "#model_keys a[href=?]", back_url
  end

  test "saves a verified key" do
    with_provider_response(200) do
      post provider_credentials_path, params: { provider_credential: { api_key: "sk-good" } }
    end

    assert_redirected_to provider_credentials_path
    assert users(:one).provider_credentials.sole.status_valid?
    follow_redirect!
    assert_select "#provider_deepseek", /Verificada/
  end

  test "multiple provider keys coexist and their forms select the correct provider" do
    providers = %w[deepseek anthropic openai gemini grok kimi]
    with_provider_response(200) do
      providers.each do |provider|
        get new_provider_credential_path(provider: provider)
        assert_response :success
        assert_select 'input[type=hidden][name="provider_credential[provider]"][value=?]', provider

        post provider_credentials_path, params: { provider_credential: { provider: provider, api_key: "key-#{provider}" } }
        assert_redirected_to provider_credentials_path
      end
    end

    follow_redirect!
    providers.each do |provider|
      assert_select "#provider_#{provider} a[href=?]", new_provider_credential_path(provider: provider)
    end
    assert_equal providers.sort, users(:one).provider_credentials.pluck(:provider).sort
  end

  test "an unsupported provider cannot replace a configured key" do
    credential = users(:one).provider_credentials.create!(api_key: "sk-old")

    post provider_credentials_path, params: { provider_credential: { provider: "unsupported", api_key: "sk-new" } }

    assert_response :unprocessable_entity
    assert_equal "sk-old", credential.reload.api_key
  end

  test "replaces the existing key" do
    users(:one).provider_credentials.create!(api_key: "sk-old")

    with_provider_response(200) do
      post provider_credentials_path, params: { provider_credential: { api_key: "sk-new" } }
    end

    assert_equal "sk-new", users(:one).provider_credentials.sole.api_key
  end

  test "rejects a key the provider refuses" do
    with_provider_response(401) do
      post provider_credentials_path, params: { provider_credential: { api_key: "sk-bad" } }
    end

    assert_response :unprocessable_entity
    assert_select "main nav a[aria-current=page][href=?]", provider_credentials_path
    assert_select "#error_explanation", /rechazada por el proveedor/
    assert_empty users(:one).provider_credentials
  end

  test "keeps the key unverified when the provider times out" do
    with_provider_response(Net::ReadTimeout.new) do
      post provider_credentials_path, params: { provider_credential: { api_key: "sk-slow" } }
    end

    assert users(:one).provider_credentials.sole.status_unverified?
    assert_equal I18n.t("provider_credentials.create.unverified", locale: :es), flash[:notice]
    follow_redirect!
    assert_select "#model_keys [role=status]", /No pudimos verificarla/
    assert_select "#model_keys a", "Reintentar"
  end

  test "removes only the current user's key" do
    credential = users(:one).provider_credentials.create!(api_key: "sk")
    other = users(:two).provider_credentials.create!(api_key: "sk")

    delete provider_credential_path(other)
    assert_response :not_found

    delete provider_credential_path(credential)
    assert_redirected_to provider_credentials_path
    assert_not ProviderCredential.exists?(credential.id)
  end
end
