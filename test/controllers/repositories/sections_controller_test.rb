require "test_helper"

class Repositories::SectionsControllerTest < ActionDispatch::IntegrationTest
  test "shows the push guide with both flows and an account token link on an empty repository" do
    sign_in_as users(:one)
    get repository_path("ada", "meelting")

    assert_response :success
    assert_select "nav[aria-label=?]", "Secciones del repositorio", count: 0
    assert_select "section#empty_repository #push_commands button[data-mode=new][aria-pressed=true]", "Proyecto nuevo"
    assert_select "#push_commands button[data-mode=existing][aria-pressed=false]", "Ya tengo un proyecto"
    assert_select "#push_commands [data-mode=existing][hidden] li", 3
    assert_select "#push_commands code", /git remote add origin http:\/\/www.example.com\/ada\/meelting.git/
    assert_select "#push_commands a[href=?]", access_tokens_path(back_url: repository_path("ada", "meelting", transport: :https)), "token de acceso de cuenta"
  end

  test "redirects repository sections and code references to the push guide before the first commit" do
    sign_in_as users(:one)
    home_path = repository_path("ada", "meelting")
    paths = %w[agents actions runs memory].map do |section|
      repository_section_path("ada", "meelting", section)
    end
    paths += [
      repository_pull_requests_path("ada", "meelting"),
      repository_branch_path("ada", "meelting", "main"),
      repository_commit_snapshot_path("ada", "meelting", "a" * 40),
      repository_path("ada", "meelting", ref: "main")
    ]

    paths.each do |path|
      get path
      assert_redirected_to home_path
    end

    follow_redirect!
    assert_select "#push_commands"
  end

  test "repository settings links to labels before the first commit" do
    sign_in_as users(:one)
    settings_path = repository_section_path("ada", "meelting", "settings")
    labels_path = repository_labels_path("ada", "meelting")

    get settings_path

    assert_response :success
    assert_select "h1#settings-title", "General"
    assert_select "a[aria-current=page][href=?]", settings_path
    assert_select "a[href=?]", labels_path, text: "Etiquetas"

    get labels_path

    assert_response :success
    assert_select "h1#settings-title", "Etiquetas"
    assert_select "a[aria-current=page][href=?]", labels_path
    assert_select "a[href=?]", settings_path
    new_label_path = new_repository_label_path("ada", "meelting")
    assert_select "header a[data-turbo-frame=label_modal][href=?]", new_label_path
    assert_select "turbo-frame#label_modal"
    assert_select "form[action=?]", labels_path, count: 0

    get new_label_path

    assert_response :success
    assert_select "turbo-frame#label_modal[target=_top] dialog[data-controller=dialog]" do
      assert_select "form[action=?]", labels_path
      assert_select "a[href=?]", labels_path, text: "Cancelar"
    end
    assert_select "meta[name=turbo-cache-control][content=no-cache]"

    headers = { "Turbo-Frame" => "label_modal" }
    get new_label_path, headers: headers

    assert_response :success
    assert_select "turbo-frame#label_modal dialog[data-controller=dialog] form[action=?]", labels_path

    post labels_path, params: { label: { name: "bad label" } }, headers: headers

    assert_response :unprocessable_entity
    assert_select "dialog#label_dialog #error_explanation"

    post labels_path, params: { label: { name: "bug" } }, headers: headers

    assert_response :see_other
    assert_redirected_to labels_path
    follow_redirect! headers: headers
    assert_select "meta[name=turbo-visit-control][content=reload]"
    assert_select "li h3", "Error"
    label = repositories(:meelting).labels.find_by!(name: "bug")
    delete_path = repository_label_path("ada", "meelting", label)
    assert_select "button[type=button][aria-controls=?]", "delete_label_#{label.id}", text: "Eliminar"
    assert_select "dialog#delete_label_#{label.id}" do
      assert_select "p", "¿Quieres eliminar la etiqueta «Error» de este repositorio?"
      assert_select "button[type=button][autofocus]", "Cancelar"
      assert_select "form[action=?]", delete_path do
        assert_select "input[name=_method][value=delete]"
        assert_select "button[type=submit]", "Eliminar"
      end
    end
  end

  test "shows the phase that builds each section other than code" do
    with_git_root do
      create_bare_repository(repositories(:meelting), files: { "README.md" => "# Meelting\n" })
      sign_in_as users(:one)

      { "agents" => 3, "actions" => 3, "settings" => 2, "runs" => 3, "memory" => 4 }.each do |section, phase|
        get repository_section_path("ada", "meelting", section)

        assert_response :success
        assert_select "p", "Disponible en la fase #{phase}."
        assert_select "#code_header", 0
        assert_select "nav[aria-label=?] a[aria-current=page]", "Secciones del repositorio", count: %w[runs memory].include?(section) ? 0 : 1
        assert_select "nav[aria-label=?] li[role=presentation]", "Secciones del repositorio", count: 0
      end
    end
  end

  test "code shows the header, toolbar, file table and repository documents" do
    with_git_root do
      create_bare_repository(repositories(:meelting), files: {
        "README.md" => "# Meelting\n",
        "CONTRIBUTING.md" => "# How to help\n",
        "LICENSE" => Rails.root.join("LICENSE").read,
        "AGENT.md" => "# Agent instructions\n",
        "app/models/user.rb" => "class User; end\n",
        ".project/overview.md" => "Overview\n"
      }, symlinks: { "CLAUDE.md" => "AGENT.md" })
      sign_in_as users(:one)

      get repository_path("ada", "meelting")

      assert_response :success
      assert_select "nav[aria-label=?] a[aria-current=page]", "Secciones del repositorio", count: 1
      assert_select "#code_header h1.sr-only", "Meelting"
      assert_select "#tree_breadcrumb", 0
      assert_select "#code_header p", "Open source forge for working with AI agents"
      assert_select "#code_header button[disabled]", 0
      assert_select "#copy_path", 0
      assert_select "#history_link[href=?]", repository_commits_path("ada", "meelting")
      assert_equal %w[.project app AGENT.md CLAUDE.md CONTRIBUTING.md LICENSE README.md], css_select("#file_tree [data-node]").map { |node_| node_["data-node"] }
      assert_select "#clone_menu code", "http://www.example.com/ada/meelting.git"
      assert_select "#clone_token_notice", 0
      assert_select "#clone_actions a[href=?]", repository_archive_path("ada", "meelting", "main.zip")
      assert_select "#branch_menu summary", /main/
      assert_select "#last_commit", /Initial commit/
      assert_select "#last_commit", /1 confirmación/
      assert_equal %w[.project app AGENT.md CLAUDE.md CONTRIBUTING.md LICENSE README.md], css_select("#file_table [data-entry]").map { |row_| row_["data-entry"] }
      assert_select "#file_table [data-entry='app'] a[href=?]", repository_tree_path("ada", "meelting", "app")
      assert_select "#file_table [data-entry='README.md'] a[href=?]", repository_blob_path("ada", "meelting", "README.md")
      assert_select "#file_table [data-entry='.project'] .text-lime-deep", ".project"
      assert_select "#readme .grid-cols-5 label.relative input[type=radio]", count: 5
      assert_select "#readme label[for=repository_document_readme] input[checked][value=readme]", count: 1
      assert_select "#readme label[for=repository_document_agent]", "AGENT.md"
      assert_select "#readme label[for=repository_document_claude]", "CLAUDE.md"
      assert_select '#readme [data-document="agent"] .markdown-body h1#user-content-agent-agent-instructions', "Agent instructions"
      assert_select '#readme [data-document="claude"] .markdown-body h1#user-content-claude-agent-instructions', "Agent instructions"
      assert_select "#readme label[for=repository_document_contributing]", "Contribución"
      assert_select "#readme label[for=repository_document_license]", "Licencia AGPL-3.0"
      assert_select "#readme .markdown-body h1", "Meelting"
      assert_select "#readme .markdown-body h1", "How to help"
      assert_select "#readme section", /GNU AFFERO GENERAL PUBLIC LICENSE/
    end
  end

  test "code browses another branch through the ref param" do
    with_git_root do
      repository = repositories(:meelting)
      create_bare_repository(repository, files: { "README.md" => "# Meelting\n" })
      repository.git.create_ref("refs/heads/feature", repository.head_sha)
      sign_in_as users(:one)

      get repository_path("ada", "meelting", ref: "feature")

      assert_response :success
      assert_select "#branch_menu summary", /feature/
      assert_select "#branch_menu a[href=?]", repository_branch_path("ada", "meelting", "main"), /main/
      assert_select "#file_table [data-entry='README.md'] a[href=?]", repository_blob_path("ada", "meelting", "README.md", ref: "feature")
    end
  end

  test "code browses a tag and offers the owner to create a branch" do
    with_git_root do
      repository = repositories(:meelting)
      create_bare_repository(repository, files: { "README.md" => "# Meelting\n" })
      repository.git.create_ref("refs/tags/v1", repository.head_sha)
      sign_in_as users(:one)

      get repository_path("ada", "meelting", ref: "v1")

      assert_response :success
      assert_select "#branch_menu summary", /v1/
      assert_select "#branch_create_form input[name='branch[from]'][value=v1]"
    end
  end

  test "code returns not found for an unknown branch" do
    with_git_root do
      create_bare_repository(repositories(:meelting), files: { "README.md" => "# Meelting\n" })
      sign_in_as users(:one)

      get repository_path("ada", "meelting", ref: "missing")

      assert_response :not_found
    end
  end

  test "hides private repositories of other users" do
    sign_in_as users(:one)
    get repository_path("alan", "secret-notes")

    assert_response :not_found
  end

  test "shows a public repository to visitors without owner actions" do
    with_git_root do
      create_bare_repository(repositories(:public_notes), files: { "README.md" => "# Notes\n" })

      [nil, users(:one)].each do |viewer|
        viewer ? sign_in_as(viewer) : sign_out
        get repository_path("alan", "notes")

        assert_response :success
        assert_select "#code_header h1.sr-only", "Notes"
        assert_select "#code_header button[disabled]", 0
        assert_select "#clone_menu code", "http://www.example.com/alan/notes.git"
        assert_select "#clone_token_notice", 0
        assert_select "#readme .markdown-body h1", "Notes"
      end
    end
  end

  test "shows an empty public repository to visitors without push commands" do
    get repository_path("alan", "notes")

    assert_response :success
    assert_select "#empty_repository p", "This repository has no code yet."
    assert_select "#push_commands", 0
  end

  test "requires the username of the owner" do
    sign_in_as users(:one)
    get repository_path("alan", "meelting")

    assert_response :not_found
  end

  test "rejects unknown sections" do
    sign_in_as users(:one)

    assert_raises(ActionController::UrlGenerationError) { repository_section_path("ada", "meelting", "wiki") }
    assert_raises(ActionController::UrlGenerationError) { repository_section_path("ada", "meelting", "code") }
  end

  test "hides private repositories without a session" do
    get repository_path("ada", "meelting")

    assert_response :not_found
  end
end
