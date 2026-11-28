require "test_helper"

class Molecules::Brand::ComponentTest < ViewComponent::TestCase
  test "links to root labelled with the brand name and shows it lowercase in braces" do
    brand = render_inline(Molecules::Brand::Component.new)

    assert_equal ApplicationHelper::APP_NAME, brand.css("a[href='/']").attr("aria-label").value
    assert_equal "{meeltıng}", brand.css("a").text.gsub(/\s/, "")
  end

  test "dark tone uses ink text with deep accent braces and i dot" do
    brand = render_inline(Molecules::Brand::Component.new(tone: :dark))

    assert_includes brand.css("a").attr("class").value, "text-ink"
    assert_equal 2, brand.css("span.text-lime-deep").size
    assert_equal 1, brand.css("span.rounded-full.bg-lime-deep").size
  end

  test "light tone uses ink text with deep accent braces and i dot for the stone shell" do
    brand = render_inline(Molecules::Brand::Component.new(tone: :light))

    assert_includes brand.css("a").attr("class").value, "text-ink"
    assert_equal 2, brand.css("span.text-lime-deep").size
    assert_equal 1, brand.css("span.rounded-full.bg-lime-deep").size
  end

  test "compact renders braces around an ink dot without the name" do
    brand = render_inline(Molecules::Brand::Component.new(tone: :light, compact: true))

    assert_equal ApplicationHelper::APP_NAME, brand.css("a[href='/']").attr("aria-label").value
    assert_equal "{}", brand.css("a").text.gsub(/\s/, "")
    assert_equal 1, brand.css("a span.rounded-full.bg-ink").size
  end
end
