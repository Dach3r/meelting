require "test_helper"

class Repositories::ArchivesControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:one) }

  test "streams a zip of the branch with the repository folder as prefix" do
    with_git_root do
      create_bare_repository(repositories(:meelting), files: { "README.md" => "# Meelting\n" })

      get repository_archive_path("ada", "meelting", "main.zip")

      assert_response :success
      assert_equal "application/zip", response.media_type
      assert_match 'attachment; filename="meelting-main.zip"', response.headers["Content-Disposition"]
      assert response.body.start_with?("PK")
      assert_includes response.body, "meelting-main/README.md"
    end
  end

  test "streams a tar.gz of a branch with slashes in its name" do
    with_git_root do
      create_bare_repository(repositories(:meelting), files: { "README.md" => "# Meelting\n" }, branch: "feature/x")

      get repository_archive_path("ada", "meelting", "feature/x.tar.gz")

      assert_response :success
      assert_equal "application/gzip", response.media_type
      assert_match 'filename="meelting-feature-x.tar.gz"', response.headers["Content-Disposition"]
      assert_includes Zlib.gunzip(response.body), "meelting-feature-x/README.md"
    end
  end

  test "unknown branches, formats and empty repositories are not found" do
    with_git_root do
      get repository_archive_path("ada", "meelting", "main.zip")
      assert_response :not_found

      create_bare_repository(repositories(:meelting), files: { "README.md" => "x" })
      get repository_archive_path("ada", "meelting", "missing.zip")
      assert_response :not_found
      get repository_archive_path("ada", "meelting", "main.rar")
      assert_response :not_found
    end
  end

  test "hides private repositories of other users" do
    get repository_archive_path("alan", "secret-notes", "main.zip")

    assert_response :not_found
  end

  test "hides private repositories without a session" do
    sign_out

    get repository_archive_path("ada", "meelting", "main.zip")

    assert_response :not_found
  end
end
