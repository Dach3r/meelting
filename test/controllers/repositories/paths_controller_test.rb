require "test_helper"

class Repositories::PathsControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:one) }

  test "lists every file path of the branch as json" do
    with_git_root do
      create_bare_repository(repositories(:meelting), files: { "README.md" => "# Meelting\n", "app/models/user.rb" => "class User; end\n" })

      get repository_paths_path("ada", "meelting")

      assert_response :success
      assert_equal %w[README.md app/models/user.rb], response.parsed_body
    end
  end

  test "returns not found for an unknown branch" do
    with_git_root do
      create_bare_repository(repositories(:meelting), files: { "README.md" => "# Meelting\n" })

      get repository_paths_path("ada", "meelting", ref: "missing")

      assert_response :not_found
    end
  end

  test "hides private repositories without a session" do
    sign_out
    get repository_paths_path("ada", "meelting")

    assert_response :not_found
  end
end
