require "test_helper"

class SidebarTest < ActionDispatch::IntegrationTest
  test "authenticated pages render the sidebar in order" do
    sign_in_as users(:one)
    get user_repositories_path("ada")

    assert_select "nav[aria-label='Navegación del espacio de trabajo']" do
      assert_select "a[href=?]", root_path
      assert_select "a[href=?]", runs_path
      assert_select "a[href=?]", user_repositories_path("ada"), text: "Mis repositorios"
    end
  end

  test "renders the rail by default and the expanded sidebar when its cookie says so" do
    sign_in_as users(:one)
    get root_path
    assert_select "body[data-sidebar-expanded]", count: 0

    cookies[ApplicationHelper::SIDEBAR_COOKIE] = "1"
    get root_path
    assert_select "body[data-sidebar-expanded]"
  end

  test "opens the sidebar by default for guests unless they collapsed it" do
    get user_path("alan")
    assert_select "body[data-sidebar-expanded]"

    cookies[ApplicationHelper::SIDEBAR_COOKIE] = "0"
    get user_path("alan")
    assert_select "body[data-sidebar-expanded]", count: 0
  end

  test "the sidebar is absent for guests" do
    get unauthenticated_root_path

    assert_select "nav[aria-label='Navegación del espacio de trabajo']", count: 0
  end

  test "preview shows counters and mirror dots in development" do
    in_development do
      sign_in_as users(:one)
      get root_path(preview: "inbox")
    end

    assert_select "a[href=?] span[aria-label=?]", root_path, "3 pendientes"
    assert_select "a[href=?] [role=img][aria-label=?]", runs_path, "1 runs en curso"
  end

  test "preview no_repositories does not label real data as preview" do
    in_development do
      sign_in_as users(:one)
      get root_path(preview: "no_repositories")
    end

    assert_select "*", text: /Datos de ejemplo/, count: 0
  end
end
