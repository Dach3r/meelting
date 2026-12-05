require "test_helper"

class Repositories::FileEditsControllerTest < ActionDispatch::IntegrationTest
  setup do
    License.sync_catalog
    sign_in_as users(:one)
  end

  test "asks anonymous visitors to sign in" do
    sign_out

    get repository_edit_file_path("ada", "meelting", "README.md", ref: "main")

    assert_redirected_to new_session_path
  end

  test "shows the editor with the file content to the owner" do
    with_git_root do
      create_bare_repository(repositories(:meelting), files: { "README.md" => "# Meelting\n" })

      get repository_edit_file_path("ada", "meelting", "README.md", ref: "main")

      assert_response :success
      assert_select "#file_edit_path[value=?]", "README.md"
      assert_equal "# Meelting\n", css_select("#file_editor").first["data-file-editor-content-value"]
      assert_select "#file_edit_base_commit[value=?]", repositories(:meelting).head_sha
      assert_select "#file_edit_show_preview", 1
    end
  end

  test "shows the folders as breadcrumb and only the file name as editable" do
    with_git_root do
      create_bare_repository(repositories(:meelting), files: { "app/channels/connection.rb" => "x\n" })

      get repository_edit_file_path("ada", "meelting", "app/channels/connection.rb", ref: "main")

      assert_response :success
      assert_select "span.text-muted", text: "app /"
      assert_select "span.text-muted", text: "channels /"
      assert_select "#file_edit_path[value=?]", "connection.rb"
      assert_select "input[name=?][value=?]", "file_edit[directory]", "app/channels/"
    end
  end

  test "hides the preview tab for files that are not Markdown" do
    with_git_root do
      create_bare_repository(repositories(:meelting), files: { "lib/tool.rb" => "puts 1\n" })

      get repository_edit_file_path("ada", "meelting", "lib/tool.rb", ref: "main")

      assert_response :success
      assert_select "#file_edit_show_preview", 0
    end
  end

  test "shows the file tree beside the editor, linking files to their editors" do
    with_git_root do
      create_bare_repository(repositories(:meelting), files: { "README.md" => "# Meelting\n", "lib/tool.rb" => "x" })

      get repository_edit_file_path("ada", "meelting", "README.md", ref: "main")

      assert_response :success
      assert_select "#file_tree"
      assert_select "[data-node='README.md'] a[href=?][aria-current=page]", "/ada/repositories/meelting/edit/README.md?ref=main"
      assert_select "[data-node=lib] a[href=?]", "/ada/repositories/meelting/tree/lib"
    end
  end

  test "does not offer editing to someone who cannot write the repository" do
    with_git_root do
      create_bare_repository(repositories(:public_notes), files: { "README.md" => "Notes\n" })
      sign_in_as users(:one)

      get repository_edit_file_path("alan", "public_notes", "README.md", ref: "main")

      assert_response :not_found
    end
  end

  test "does not edit snapshots or tags" do
    with_git_root do
      create_bare_repository(repositories(:meelting), files: { "README.md" => "# Meelting\n" })
      sha = repositories(:meelting).head_sha

      get repository_edit_file_path("ada", "meelting", "README.md", ref: "commit:#{sha}")

      assert_response :not_found
    end
  end

  test "commits an edit to the branch and returns to the file" do
    with_git_root do
      repository = repositories(:meelting)
      create_bare_repository(repository, files: { "README.md" => "# Meelting\n" })

      patch repository_edit_file_path("ada", "meelting", "README.md", ref: "main"), params: {
        file_edit: { directory: "", name: "README.md", content: "# Meelting\r\nHello\r\n", base_commit: repository.head_sha, commit_to: "branch", summary: "Greet" }
      }

      assert_redirected_to repository_blob_path("ada", "meelting", "README.md")
      assert_equal "# Meelting\nHello\n", repository.git.blob_at("main", "README.md")
      assert_equal "Greet", repository.git.log(repository.head_sha, limit: 1).first.subject
    end
  end

  test "renames a file while editing it" do
    with_git_root do
      repository = repositories(:meelting)
      create_bare_repository(repository, files: { "notes.txt" => "x\n" })

      patch repository_edit_file_path("ada", "meelting", "notes.txt", ref: "main"), params: {
        file_edit: { directory: "docs/", name: "notes.md", content: "x\n", base_commit: repository.head_sha, commit_to: "branch" }
      }

      assert_redirected_to repository_blob_path("ada", "meelting", "docs/notes.md")
      assert_nil repository.git.blob_at("main", "notes.txt")
      assert_equal "x\n", repository.git.blob_at("main", "docs/notes.md")
    end
  end

  test "creates a new file in the requested folder" do
    with_git_root do
      repository = repositories(:meelting)
      create_bare_repository(repository, files: { "README.md" => "# Meelting\n" })

      get repository_new_file_path("ada", "meelting", "docs", ref: "main")
      assert_response :success
      assert_select "input[name=?][value=?]", "file_edit[directory]", "docs/"
      assert_select "#file_edit_path[value=?]", ""

      post repository_new_file_path("ada", "meelting", ref: "main"), params: {
        file_edit: { directory: "docs/", name: "guide.md", content: "Guide\n", base_commit: repository.head_sha, commit_to: "branch" }
      }

      assert_redirected_to repository_blob_path("ada", "meelting", "docs/guide.md")
      assert_equal "Guide\n", repository.git.blob_at("main", "docs/guide.md")
    end
  end

  test "commits to a new branch and opens a pull request from it" do
    with_git_root do
      repository = repositories(:meelting)
      create_bare_repository(repository, files: { "README.md" => "# Meelting\n" })
      base = repository.head_sha

      patch repository_edit_file_path("ada", "meelting", "README.md", ref: "main"), params: {
        file_edit: { directory: "", name: "README.md", content: "Changed\n", base_commit: base, commit_to: "new_branch", new_branch: "edit-1" }
      }

      assert_redirected_to new_repository_pull_request_path("ada", "meelting", diff: "edit-1...main")
      assert_equal base, repository.git.resolve("main")
      assert_equal "Changed\n", repository.git.blob_at("edit-1", "README.md")
    end
  end

  test "shows the upstream change and keeps the typed text when the file changed meanwhile" do
    with_git_root do
      repository = repositories(:meelting)
      create_bare_repository(repository, files: { "README.md" => "# Meelting\n" })
      base = repository.head_sha
      Repositories::SaveFile.call(repository, user: users(:one), branch: "main", path: "README.md", original_path: "README.md",
        content: "Changed upstream\n", base_commit: base)

      patch repository_edit_file_path("ada", "meelting", "README.md", ref: "main"), params: {
        file_edit: { directory: "", name: "README.md", content: "My version\n", base_commit: base, commit_to: "branch" }
      }

      assert_response :unprocessable_entity
      assert_select "#file_edit_error"
      assert_select "#file_edit_conflict"
      assert_equal "My version\n", css_select("#file_editor").first["data-file-editor-content-value"]
      assert_select "#file_edit_base_commit[value=?]", repository.head_sha
      assert_select "#file_edit_conflict", /Changed upstream/
    end
  end

  test "previews Markdown as rendered HTML" do
    with_git_root do
      create_bare_repository(repositories(:meelting), files: { "README.md" => "# Meelting\n" })

      post repository_file_edit_preview_path("ada", "meelting", ref: "main"), params: { content: "## Hello\n", path: "README.md" }

      assert_response :success
      assert_select "h2", "Hello"
    end
  end

  test "highlights the edited source line by line" do
    with_git_root do
      create_bare_repository(repositories(:meelting), files: { "README.md" => "# Meelting\n" })

      post repository_file_edit_highlight_path("ada", "meelting", ref: "main"), params: { content: "def hi\n  1\nend\n", path: "app.rb" }

      assert_response :success
      assert_select "span.block", 3
      assert_select "span.k", "def"
    end
  end

  test "escapes source that has no lexer" do
    with_git_root do
      create_bare_repository(repositories(:meelting), files: { "README.md" => "# Meelting\n" })

      post repository_file_edit_highlight_path("ada", "meelting", ref: "main"), params: { content: "<b>x</b>\n", path: "notes.zzz" }

      assert_response :success
      assert_select "b", count: 0
      assert_includes response.body, "&lt;b&gt;x&lt;/b&gt;"
    end
  end
end
