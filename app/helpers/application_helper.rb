module ApplicationHelper
  APP_NAME = "Meelting".freeze
  SIDEBAR_COOKIE = "sidebar_expanded".freeze
  FILE_TREE_COOKIE = "file_tree_collapsed".freeze

  def sidebar_expanded?
    return !authenticated? unless cookies.key?(SIDEBAR_COOKIE)

    cookies[SIDEBAR_COOKIE] == "1"
  end

  def file_tree_collapsed?
    cookies[FILE_TREE_COOKIE] == "1"
  end

  def theme_preference
    Current.user.theme if Current.user && !Current.user.theme_system?
  end

  def format_duration(seconds)
    minutes, secs = seconds.divmod(60)
    "#{minutes}m #{format("%02d", secs)}s"
  end
end
