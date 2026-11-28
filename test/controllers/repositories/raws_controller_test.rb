require "test_helper"

class Repositories::RawsControllerTest < ActionDispatch::IntegrationTest
  PNG = "\x89PNG\r\n\x1A\n\x00\x00\x00\rIHDR".b

  setup { sign_in_as users(:one) }

  test "serves media with its type, sandboxed" do
    with_git_root do
      create_bare_repository(repositories(:meelting), files: { "logo.png" => PNG, "logo.svg" => %(<svg xmlns="http://www.w3.org/2000/svg"><script>alert(1)</script></svg>) })

      get repository_raw_path("ada", "meelting", "logo.png")
      assert_response :success
      assert_equal "image/png", response.media_type
      assert_equal PNG, response.body.b
      assert_match "inline", response.headers["Content-Disposition"]
      assert_match "sandbox", response.headers["Content-Security-Policy"]
      assert_equal "nosniff", response.headers["X-Content-Type-Options"]

      get repository_raw_path("ada", "meelting", "logo.svg")
      assert_equal "image/svg+xml", response.media_type
      assert_match "sandbox", response.headers["Content-Security-Policy"]
    end
  end

  test "serves text as plain text, even html" do
    with_git_root do
      create_bare_repository(repositories(:meelting), files: { "page.html" => "<script>alert(1)</script>\n" })

      get repository_raw_path("ada", "meelting", "page.html")

      assert_equal "text/plain", response.media_type
      assert_match "inline", response.headers["Content-Disposition"]
    end
  end

  test "downloads binaries and on request" do
    with_git_root do
      create_bare_repository(repositories(:meelting), files: { "app.bin" => "\x7FELF\x00".b, "notes.txt" => "hi\n" })

      get repository_raw_path("ada", "meelting", "app.bin")
      assert_equal "application/octet-stream", response.media_type
      assert_match "attachment", response.headers["Content-Disposition"]

      get repository_raw_path("ada", "meelting", "notes.txt", download: 1)
      assert_match(/attachment; filename="notes.txt"/, response.headers["Content-Disposition"])
    end
  end

  test "serves byte ranges for media players" do
    with_git_root do
      create_bare_repository(repositories(:meelting), files: { "clip.mp4" => "\x00\x00\x00\x18ftypmp42abcdef".b })

      get repository_raw_path("ada", "meelting", "clip.mp4"), headers: { "Range" => "bytes=4-7" }
      assert_response :partial_content
      assert_equal "ftyp", response.body
      assert_equal "bytes 4-7/18", response.headers["Content-Range"]
      assert_equal "bytes", response.headers["Accept-Ranges"]

      get repository_raw_path("ada", "meelting", "clip.mp4"), headers: { "Range" => "bytes=-6" }
      assert_equal "abcdef", response.body

      get repository_raw_path("ada", "meelting", "clip.mp4"), headers: { "Range" => "bytes=0-1,4-5" }
      assert_response :success
      assert_equal 18, response.body.bytesize
    end
  end

  test "pdfs are not sandboxed so the browser viewer can render them" do
    with_git_root do
      create_bare_repository(repositories(:meelting), files: { "doc.pdf" => "%PDF-1.4\n" })

      get repository_raw_path("ada", "meelting", "doc.pdf")

      assert_equal "application/pdf", response.media_type
      assert_nil response.headers["Content-Security-Policy"]
    end
  end

  test "missing files and other users' repositories are not found" do
    with_git_root do
      create_bare_repository(repositories(:meelting), files: { "a.txt" => "x" })

      get repository_raw_path("ada", "meelting", "nope.txt")
      assert_response :not_found
    end

    get repository_raw_path("alan", "notes", "a.txt")
    assert_response :not_found
  end
end
