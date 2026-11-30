require "test_helper"

class Organisms::ScopePicker::ComponentTest < ViewComponent::TestCase
  test "renders one tab and panel per group with the token's scopes checked" do
    node = render_inline(Organisms::ScopePicker::Component.new(access_token: AccessToken.new(scopes: %w[git_write])))

    assert_equal %w[git api], node.css("[role=tab]").map { _1["data-group"] }
    assert_equal %w[git api], node.css("[role=tabpanel]").map { _1["data-group"] }
    assert_equal %w[git_write], node.css("input[type=checkbox][checked]").map { _1["value"] }
    assert_equal "1/2", node.css("[data-scope-picker-target=count][data-group=git]").text
    assert_equal "0/1", node.css("[data-scope-picker-target=count][data-group=api]").text
  end

  test "covers every known scope" do
    node = render_inline(Organisms::ScopePicker::Component.new(access_token: AccessToken.new))

    assert_equal AccessToken::SCOPES.sort, node.css("input[type=checkbox]").map { _1["value"] }.sort
  end
end
