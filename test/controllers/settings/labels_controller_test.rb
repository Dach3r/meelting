require "test_helper"

class Settings::LabelsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    @repository = repositories(:meelting)
  end

  test "lists the labels of every repository the user owns in settings" do
    sign_in_as @user
    label = @repository.labels.create!(name: "backend")

    get settings_section_path("labels")

    assert_response :success
    assert_select "nav a[aria-current=page][href=?]", settings_section_path("labels")
    assert_select "li##{ActionView::RecordIdentifier.dom_id(label)} h3", "backend"
    assert_select "form[action=?]", settings_labels_path
  end

  test "creates a label in one of the user's repositories" do
    sign_in_as @user

    assert_difference -> { @repository.labels.count }, 1 do
      post settings_labels_path, params: { label: { repository_id: @repository.id, name: "Backend" } }
    end

    assert_redirected_to settings_section_path("labels")
    assert_equal "backend", @repository.labels.find_by!(name: "backend").name
  end

  test "rejects a repository the user does not own" do
    sign_in_as @user
    other = repositories(:public_notes)

    assert_no_difference -> { Label.count } do
      post settings_labels_path, params: { label: { repository_id: other.id, name: "backend" } }
    end

    assert_response :not_found
  end

  test "reports invalid names as an alert" do
    sign_in_as @user

    assert_no_difference -> { Label.count } do
      post settings_labels_path, params: { label: { repository_id: @repository.id, name: "bad label" } }
    end

    assert_redirected_to settings_section_path("labels")
    assert_predicate flash[:alert], :present?
  end

  test "deletes only the user's own labels" do
    sign_in_as @user
    label = @repository.labels.create!(name: "backend")

    delete settings_label_path(label)

    assert_redirected_to settings_section_path("labels")
    assert_not Label.exists?(label.id)
  end

  test "cannot delete a label from another user's repository" do
    sign_in_as @user
    label = repositories(:public_notes).labels.create!(name: "backend")

    delete settings_label_path(label)

    assert_response :not_found
    assert Label.exists?(label.id)
  end

  test "requires authentication" do
    post settings_labels_path, params: { label: { repository_id: @repository.id, name: "backend" } }

    assert_redirected_to new_session_path
  end
end
