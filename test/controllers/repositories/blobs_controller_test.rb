require "test_helper"

class Repositories::BlobsControllerTest < ActionDispatch::IntegrationTest
  PNG = "\x89PNG\r\n\x1A\n\x00\x00\x00\rIHDR".b

  setup do
    License.sync_catalog
    sign_in_as users(:one)
  end

  test "shows a recognized license file with its summary" do
    with_git_root do
      create_bare_repository(repositories(:meelting), files: { "LICENSE" => License.find_by!(key: "mit").render(user: users(:one)) })

      get repository_blob_path("ada", "meelting", "LICENSE")

      assert_response :success
      assert_select "#license_summary h2", "MIT License"
      assert_select "#license_summary [data-group=permissions] li", "Uso comercial"
      assert_select "#license_summary [data-group=conditions] li", "Aviso de licencia y derechos de autor"
      assert_select "#license_summary [data-group=limitations] li", "Responsabilidad"
      assert_select "#blob[data-kind=text] td", /Copyright \(c\) \d{4} Ada Lovelace/
    end
  end

  test "shows other files as plain text without a summary" do
    with_git_root do
      create_bare_repository(repositories(:meelting), files: { "LICENSE" => Rails.root.join("LICENSE").read, "docs/notes.txt" => "<b>hi</b>\n" })

      get repository_blob_path("ada", "meelting", "docs/notes.txt")

      assert_response :success
      assert_select "#license_summary", 0
      assert_select "#blob_breadcrumb a[href=?]", repository_path("ada", "meelting"), "meelting"
      assert_select "#blob_breadcrumb a[href=?]", repository_tree_path("ada", "meelting", "docs"), "docs"
      assert_select "#blob_breadcrumb [aria-current=page]", "notes.txt"
      assert_select "#blob[data-kind=text] tr#L1 td", "<b>hi</b>"
      assert_select "#blob_header", /1 línea/
      assert_select "#blob_header", /1 de código/
      assert_select "#last_commit", /Initial commit/
      assert_select "#last_commit a[href=?]", repository_commits_path("ada", "meelting", "docs/notes.txt"), "1 confirmación"
      assert_select "#blob_navigation_header #copy_path [data-clipboard-target=source]", "docs/notes.txt"
      assert_select "#blob_navigation_header #history_link[href=?]", repository_commits_path("ada", "meelting", "docs/notes.txt")
      assert_select "#file_tree [data-node='docs/notes.txt'] a[aria-current=page]"
      assert_select "#blob_raw[href=?]", "/ada/repositories/meelting/raw/docs/notes.txt"
      assert_select "#blob_download[href=?]", "/ada/repositories/meelting/raw/docs/notes.txt?download=1"
    end
  end

  test "an unrecognized license file has no summary" do
    with_git_root do
      create_bare_repository(repositories(:meelting), files: { "LICENSE" => "All rights reserved.\n" })

      get repository_blob_path("ada", "meelting", "LICENSE")

      assert_select "#license_summary", 0
      assert_select "#blob[data-kind=text]"
    end
  end

  test "embeds images, pdfs, video and audio through the raw endpoint" do
    with_git_root do
      create_bare_repository(repositories(:meelting), files: {
        "logo.png" => PNG, "logo.svg" => %(<svg xmlns="http://www.w3.org/2000/svg"/>), "doc.pdf" => "%PDF-1.4\n",
        "clip.mp4" => "\x00\x00\x00\x18ftypmp42".b, "song.mp3" => "ID3\x03\x00".b
      })

      { "logo.png" => "img", "logo.svg" => "img", "doc.pdf" => "iframe", "clip.mp4" => "video", "song.mp3" => "audio" }.each do |path_, element_|
        get repository_blob_path("ada", "meelting", path_)

        assert_response :success
        assert_select "#blob #{element_}[src=?]", "/ada/repositories/meelting/raw/#{path_}"
        assert_select "#blob_header", { text: /línea/, count: 0 }
      end
    end
  end

  test "renders csv and tsv files as tables" do
    with_git_root do
      create_bare_repository(repositories(:meelting), files: { "data.csv" => "name,age\nAda,36\n", "data.tsv" => "a\tb\n1\t2\n" })

      get repository_blob_path("ada", "meelting", "data.csv")
      assert_equal %w[name age], css_select("#blob[data-kind=table] thead th").map(&:text)
      assert_equal %w[Ada 36], css_select("#blob[data-kind=table] tbody td").map(&:text)

      get repository_blob_path("ada", "meelting", "data.tsv")
      assert_equal %w[1 2], css_select("#blob[data-kind=table] tbody td").map(&:text)
    end
  end

  test "binary and oversized files offer a download instead" do
    with_git_root do
      create_bare_repository(repositories(:meelting), files: { "app.bin" => "\x7FELF\x00\x01".b, "big.txt" => "a" * (Repository::Blob::MAX_TEXT_BYTES + 1) })

      get repository_blob_path("ada", "meelting", "app.bin")
      assert_select "#blob_unavailable", /archivo binario/
      assert_select "#blob_unavailable a[href=?]", "/ada/repositories/meelting/raw/app.bin?download=1"

      get repository_blob_path("ada", "meelting", "big.txt")
      assert_select "#blob_unavailable", /demasiado grande/
    end
  end

  test "missing files, directories and empty repositories are not found" do
    with_git_root do
      get repository_blob_path("ada", "meelting", "LICENSE")
      assert_response :not_found

      create_bare_repository(repositories(:meelting), files: { "docs/notes.txt" => "x" })
      get repository_blob_path("ada", "meelting", "nope.txt")
      assert_response :not_found
      get repository_blob_path("ada", "meelting", "docs")
      assert_response :not_found
    end
  end

  test "scopes repositories to the current user" do
    get repository_blob_path("alan", "notes", "LICENSE")

    assert_response :not_found
  end

  test "offers editing to the owner on a branch and hides it on snapshots" do
    with_git_root do
      repository = repositories(:meelting)
      create_bare_repository(repository, files: { "docs/notes.txt" => "hi\n" })

      get repository_blob_path("ada", "meelting", "docs/notes.txt")
      assert_select "#blob_edit[href=?]", repository_edit_file_path("ada", "meelting", "docs/notes.txt", ref: repository.default_branch)

      get repository_commit_blob_path("ada", "meelting", repository.head_sha, "docs/notes.txt")
      assert_response :success
      assert_select "#blob_edit", 0
    end
  end

  test "does not offer editing to visitors who cannot write the repository" do
    with_git_root do
      create_bare_repository(repositories(:public_notes), files: { "README.md" => "Notes\n" })
      sign_out

      get repository_blob_path("alan", "notes", "README.md")

      assert_response :success
      assert_select "#blob_edit", 0
    end
  end
end
