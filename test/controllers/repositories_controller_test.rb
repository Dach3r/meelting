require "test_helper"

class RepositoriesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    sign_in_as @user
    @original_git_root = Rails.configuration.x.git_root
    Rails.configuration.x.git_root = Pathname(Dir.mktmpdir)
  end

  teardown do
    FileUtils.rm_rf(Rails.configuration.x.git_root)
    Rails.configuration.x.git_root = @original_git_root
  end

  def valid_params(overrides = {})
    { repository: { name: "Docs", description: "Notes", visibility: "public", license_id: licenses(:mit).id }.merge(overrides) }
  end

  test "requires authentication" do
    sign_out
    get new_repository_path
    assert_redirected_to new_session_path
  end

  test "new renders the fields in order with private selected" do
    get new_repository_path
    assert_response :success
    fields = css_select("form input:not([type=hidden]), form select, form textarea").map { |field| field["name"] }.uniq
    assert_equal %w[repository[name] repository[description] repository[visibility] repository[license_id]], fields
    assert_select "#repository_name[autofocus]"
    assert_select "input#repository_description[type=text]:not([required])"
    assert_select "label[for=repository_description]", "Descripción"
    assert_select "[role=radiogroup][aria-labelledby=repository_visibility_label]"
    assert_select "a[href=?]", user_repositories_path(@user.username), "Cancelar"
    assert_select "#repository_visibility_private[checked]"
    assert_select "#repository_visibility_public[checked]", 0
  end

  test "create stores the repository for the current user" do
    assert_difference "@user.repositories.count", 1 do
      post repositories_path, params: valid_params
    end
    assert_redirected_to repository_path("ada", "docs")
    repository = @user.repositories.find_by!(slug: "docs")
    assert repository.visibility_public?
    assert_equal licenses(:mit), repository.license
    assert_equal "main", repository.default_branch
    assert repository.initialized?
    assert_equal ["LICENSE"], repository.git.ls_tree(repository.head_sha).map(&:name)
  end

  test "create without a license leaves an empty bare repository" do
    post repositories_path, params: valid_params(license_id: "")

    repository = @user.repositories.find_by!(slug: "docs")
    assert_nil repository.license
    assert repository.git_path.directory?
    assert_not repository.initialized?
  end

  test "owner can delete an empty repository from the push guide" do
    post repositories_path, params: valid_params(license_id: "")
    repository = @user.repositories.find_by!(slug: "docs")
    path = repository_path(@user.username, repository.slug)

    get path
    assert_select "button[aria-controls=delete_repository]", "Eliminar repositorio" do
      assert_select "svg[aria-hidden=true]"
    end
    assert_select "dialog#delete_repository form[action=?]", path do
      assert_select "input[name=_method][value=delete]"
      assert_select "label[for=delete_repository_password]", "Contraseña actual"
      assert_select ".nb-field-shell .nb-field-shell-icon svg"
      assert_select "input#delete_repository_password[type=password][name=password][autocomplete=current-password][placeholder=?][required]", "Tu contraseña"
      assert_select "button[type=submit]", "Eliminar repositorio"
    end

    assert_difference "Repository.count", -1 do
      delete path, params: { password: "password123" }
    end
    assert_response :see_other
    assert_redirected_to user_repositories_path(@user.username)
    assert_not repository.git_path.exist?
  end

  test "owner cannot delete a repository with a commit on another branch" do
    repository = repositories(:meelting)
    create_bare_repository(repository, branch: "other")
    path = repository_path(@user.username, repository.slug)

    get path
    assert_select "dialog#delete_repository", count: 0

    assert_no_difference "Repository.count" do
      delete path, params: { password: "password123" }
    end
    assert_redirected_to path
    assert repository.git.branch?("other")
  end

  test "owner cannot delete an empty repository without their current password" do
    post repositories_path, params: valid_params(license_id: "")
    repository = @user.repositories.find_by!(slug: "docs")
    path = repository_path(@user.username, repository.slug)

    [{}, { password: "wrong" }, { password: { unexpected: "password123" } }].each do |parameters|
      assert_no_difference "Repository.count" do
        delete path, params: parameters
      end
      assert_redirected_to path
      assert_equal I18n.t("repositories.destroy.invalid_password", locale: :es), flash[:alert]
    end
    assert repository.git_path.directory?
  end

  test "repository deletion requires a session" do
    sign_out

    assert_no_difference "Repository.count" do
      delete repository_path(@user.username, repositories(:meelting).slug), params: { password: "password123" }
    end
    assert_redirected_to new_session_path
  end

  test "repository deletion rejects requests without CSRF protection" do
    original = RepositoriesController.allow_forgery_protection
    RepositoriesController.allow_forgery_protection = true

    assert_no_difference "Repository.count" do
      delete repository_path(@user.username, repositories(:meelting).slug), params: { password: "password123" }
    end
    assert_response :unprocessable_entity
  ensure
    RepositoriesController.allow_forgery_protection = original
  end

  test "another user cannot delete a repository" do
    sign_in_as users(:two)

    assert_no_difference "Repository.count" do
      delete repository_path(@user.username, repositories(:meelting).slug), params: { password: "password123" }
    end
    assert_response :not_found
  end

  test "new offers no license first and the selectable licenses in order" do
    License.sync_catalog
    get new_repository_path

    options = css_select("input[type=radio][name='repository[license_id]']")
    assert_equal ["", *License::SELECTABLE_KEYS.map { |key_| License.find_by!(key: key_).id.to_s }], options.map { |option_| option_["value"] }
    assert_select "#repository_license_id_[checked]"
    assert_select "[data-select-menu-target=label]", "Sin licencia"
    assert_select "#repository_license_label", "Licencia"
    assert_select "fieldset[aria-labelledby=repository_license_label]"
  end

  test "create derives the slug from the name and ignores a submitted one" do
    post repositories_path, params: valid_params(name: "Los de la culpa 2026", slug: "custom")
    assert_redirected_to repository_path("ada", "los-de-la-culpa-2026")
  end

  test "new has no slug input" do
    get new_repository_path
    assert_select "#repository_slug", 0
  end

  test "create without name fails" do
    assert_no_difference "Repository.count" do
      post repositories_path, params: valid_params(name: "")
    end
    assert_response :unprocessable_entity
  end

  test "create with duplicate slug fails" do
    assert_no_difference "Repository.count" do
      post repositories_path, params: valid_params(name: repositories(:meelting).name)
    end
    assert_response :unprocessable_entity
  end

  test "create failure re-renders the form with errors" do
    post repositories_path, params: valid_params(name: "")
    assert_response :unprocessable_entity
    assert_select "#error_explanation"
    assert_select "#repository_name"
  end

  test "create ignores a submitted default branch" do
    post repositories_path, params: valid_params(default_branch: "custom")

    assert_equal "main", @user.repositories.find_by!(slug: "docs").default_branch
  end

  test "create with inactive license fails" do
    assert_no_difference "Repository.count" do
      post repositories_path, params: valid_params(license_id: licenses(:retired).id)
    end
    assert_response :unprocessable_entity
  end
end
