require "test_helper"

class Settings::LabelsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    @repository = repositories(:meelting)
  end

  test "lists the user's labels with the repositories that use them" do
    sign_in_as @user
    label = @user.labels.create!(name: "backend", repositories: [@repository])

    get settings_section_path("labels")

    assert_response :success
    assert_select "nav a[aria-current=page][href=?]", settings_section_path("labels")
    assert_select "li##{ActionView::RecordIdentifier.dom_id(label)} h3", "backend"
    assert_select "li##{ActionView::RecordIdentifier.dom_id(label)} p", @repository.name
    assert_select "form[action=?]", settings_labels_path
  end

  test "creates a label linked to the selected repositories" do
    sign_in_as @user

    assert_difference -> { @user.labels.count }, 1 do
      post settings_labels_path, params: { label: { name: "Backend", repository_ids: [@repository.id, ""] } }
    end

    label = @user.labels.find_by!(name: "backend")
    assert_equal [@repository], label.repositories.to_a
    assert_redirected_to settings_section_path("labels")
  end

  test "requires at least one repository" do
    sign_in_as @user

    assert_no_difference -> { Label.count } do
      post settings_labels_path, params: { label: { name: "backend", repository_ids: [""] } }
    end

    assert_redirected_to settings_section_path("labels")
    assert_predicate flash[:alert], :present?
  end

  test "rejects a repository the user does not own" do
    sign_in_as @user

    assert_no_difference -> { Label.count } do
      post settings_labels_path, params: { label: { name: "backend", repository_ids: [repositories(:public_notes).id] } }
    end

    assert_redirected_to settings_section_path("labels")
  end

  test "reports invalid names as an alert" do
    sign_in_as @user

    assert_no_difference -> { Label.count } do
      post settings_labels_path, params: { label: { name: "bad label", repository_ids: [@repository.id] } }
    end

    assert_redirected_to settings_section_path("labels")
    assert_predicate flash[:alert], :present?
  end

  test "updates the repositories of a label with a turbo stream" do
    sign_in_as @user
    other_repository = @user.repositories.create!(name: "Other repo")
    label = @user.labels.create!(name: "bug", repositories: [@repository])

    patch settings_label_path(label), params: { label: { repository_ids: [@repository.id, other_repository.id] } }, headers: { "Accept" => "text/vnd.turbo-stream.html" }

    assert_response :success
    assert_includes response.body, %(target="#{ActionView::RecordIdentifier.dom_id(label)}")
    assert_equal [@repository, other_repository].map(&:id).sort, label.reload.repository_ids.sort
  end

  test "deletes only the user's own labels" do
    sign_in_as @user
    label = @user.labels.create!(name: "backend", repositories: [@repository])

    delete settings_label_path(label)

    assert_redirected_to settings_section_path("labels")
    assert_not Label.exists?(label.id)
  end

  test "cannot change or delete another user's label" do
    sign_in_as @user
    label = users(:two).labels.create!(name: "backend", repositories: [repositories(:public_notes)])

    patch settings_label_path(label), params: { label: { repository_ids: [@repository.id] } }
    assert_response :not_found

    delete settings_label_path(label)
    assert_response :not_found
    assert Label.exists?(label.id)
  end

  test "requires authentication" do
    post settings_labels_path, params: { label: { name: "backend", repository_ids: [@repository.id] } }

    assert_redirected_to new_session_path
  end
end
