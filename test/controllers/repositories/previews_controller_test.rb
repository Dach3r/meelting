require "test_helper"

class Repositories::PreviewsControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:one) }

  test "returns the first lines and the last commit of a text file" do
    with_git_root do
      create_bare_repository(repositories(:meelting), files: { "bin/ci" => "#!/usr/bin/env ruby\n" + ("x\n" * 40) })

      get repository_preview_path("ada", "meelting", "bin/ci")

      assert_response :success
      assert_equal Repositories::PreviewsController::LINES, response.parsed_body["lines"].size
      assert_equal "#!/usr/bin/env ruby", response.parsed_body["lines"].first
      assert response.parsed_body["commit"]["description"].present?
    end
  end

  test "returns no lines for a binary file" do
    with_git_root do
      create_bare_repository(repositories(:meelting), files: { "app.bin" => "\x7FELF\x00".b })

      get repository_preview_path("ada", "meelting", "app.bin")

      assert_response :success
      assert_empty response.parsed_body["lines"]
    end
  end

  test "returns not found for an unknown path" do
    with_git_root do
      create_bare_repository(repositories(:meelting), files: { "README.md" => "# Meelting\n" })

      get repository_preview_path("ada", "meelting", "missing.rb")

      assert_response :not_found
    end
  end

  test "hides private repositories without a session" do
    sign_out
    get repository_preview_path("ada", "meelting", "README.md")

    assert_response :not_found
  end
end
