require "test_helper"

class Repositories::GitHttpControllerTest < ActionDispatch::IntegrationTest
  test "advertises refs of a private repository to its owner's token" do
    with_git_root do
      create_bare_repository(repositories(:meelting), files: { "README.md" => "hi" })

      get info_refs_path("ada", "meelting", "git-upload-pack"), headers: basic_auth("mlt_fixture_git")

      assert_response :success
      assert_equal "application/x-git-upload-pack-advertisement", response.media_type
      assert_includes response.body, "# service=git-upload-pack"
      assert_includes response.body, "refs/heads/main"
    end
  end

  test "asks for credentials on a private repository" do
    get info_refs_path("ada", "meelting", "git-upload-pack")

    assert_response :unauthorized
    assert_match(/Basic realm="Meelting"/, response.headers["WWW-Authenticate"])
  end

  test "rejects revoked, expired and unknown tokens" do
    %w[mlt_fixture_revoked mlt_fixture_expired mlt_nope].each do |token_|
      get info_refs_path("ada", "meelting", "git-upload-pack"), headers: basic_auth(token_)

      assert_response :unauthorized
    end
  end

  test "rejects a token without the needed scope" do
    get info_refs_path("alan", "notes", "git-upload-pack"), headers: basic_auth("mlt_fixture_other")

    assert_response :unauthorized
  end

  test "hides another user's private repository from a valid token" do
    repositories(:public_notes).update!(visibility: :private)

    get info_refs_path("alan", "notes", "git-upload-pack"), headers: basic_auth("mlt_fixture_git")

    assert_response :not_found
  end

  test "clones a public repository without credentials" do
    with_git_root do
      create_bare_repository(repositories(:public_notes))

      get info_refs_path("alan", "notes", "git-upload-pack")

      assert_response :success
    end
  end

  test "needs the owner's token to push to a public repository" do
    get info_refs_path("alan", "notes", "git-receive-pack")
    assert_response :unauthorized

    get info_refs_path("alan", "notes", "git-receive-pack"), headers: basic_auth("mlt_fixture_git")
    assert_response :not_found
  end

  test "advertises receive-pack to the owner's token" do
    with_git_root do
      create_bare_repository(repositories(:meelting))

      get info_refs_path("ada", "meelting", "git-receive-pack"), headers: basic_auth("mlt_fixture_git")

      assert_response :success
      assert_equal "application/x-git-receive-pack-advertisement", response.media_type
    end
  end

  test "refuses the dumb protocol and unknown services" do
    get "/ada/meelting.git/info/refs", headers: basic_auth("mlt_fixture_git")
    assert_response :forbidden

    get info_refs_path("ada", "meelting", "git-upload-archive"), headers: basic_auth("mlt_fixture_git")
    assert_response :forbidden
  end

  test "ignores archived repositories" do
    repositories(:meelting).update!(archived_at: Time.current)

    get info_refs_path("ada", "meelting", "git-upload-pack"), headers: basic_auth("mlt_fixture_git")

    assert_response :not_found
  end

  private

  def info_refs_path(username, slug, service)
    repository_git_info_refs_path(username, slug, service: service)
  end

  def basic_auth(token)
    { "Authorization" => ActionController::HttpAuthentication::Basic.encode_credentials("anyone", token) }
  end
end
