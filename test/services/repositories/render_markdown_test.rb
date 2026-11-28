require "test_helper"

class Repositories::RenderMarkdownTest < ActiveSupport::TestCase
  def render(text, path: "docs/guide.md", ref: "main")
    Repositories::RenderMarkdown.call(text, repository: repositories(:meelting), ref: ref, path: path)
  end

  test "renders github flavored markdown" do
    html = render("| a |\n|---|\n| 1 |\n\n- [x] done\n\n~~old~~ https://example.com\n")

    assert_includes html, "<td>1</td>"
    assert_includes html, %(<input type="checkbox" checked="" disabled="">)
    assert_includes html, "<del>old</del>"
    assert_includes html, %(<a href="https://example.com">)
  end

  test "keeps safe html and drops scripts and javascript links" do
    html = render(%(<p align="center"><img src="https://example.com/a.png" onerror="x()"></p>\n\n<script>alert(1)</script>\n\n[y](javascript:alert(1)) <input type="text">\n))

    assert_includes html, %(<p align="center"><img src="https://example.com/a.png"></p>)
    assert_not_includes html, "<script"
    assert_not_includes html, "onerror"
    assert_not_includes html, "javascript:"
    assert_not_includes html, %(type="text")
  end

  test "points relative links and images at the repository" do
    html = render("[a](setup.md#install) [b](../app/) [c](/x) [d](#top) [e](../../out.md) ![logo](img/logo.png)\n", ref: "dev")

    assert_includes html, %(href="/ada/repositories/meelting/blob/docs/setup.md?ref=dev#user-content-install")
    assert_includes html, %(href="/ada/repositories/meelting/tree/app?ref=dev")
    assert_includes html, %(href="/x")
    assert_includes html, %(href="#user-content-top")
    assert_includes html, %(href="../../out.md")
    assert_includes html, %(src="/ada/repositories/meelting/raw/docs/img/logo.png?ref=dev")
  end

  test "namespaces ids and keeps in-page links working" do
    html = render("# What is it?\n\n[go](#what-is-it) [top](#)\n\nText[^1]\n\n[^1]: Note\n\n<div id=\"blob\">x</div>\n")

    assert_includes html, %(<h1 id="user-content-what-is-it">What is it?<a href="#user-content-what-is-it" class="heading-anchor"></a></h1>)
    assert_includes html, %(<a href="#user-content-what-is-it">go</a>)
    assert_includes html, %(<a href="#">top</a>)
    assert_includes html, %(href="#user-content-fn-1" id="user-content-fnref-1")
    assert_includes html, %(<section class="footnotes">)
    assert_includes html, %(<div id="user-content-blob">)
  end

  test "highlights fenced code" do
    html = render("```ruby\ndef x; end\n```\n\n```nope\nplain\n```\n")

    assert_includes html, %(<pre lang="ruby" class="highlight"><code><span class="k">def</span>)
    assert_includes html, %(<pre lang="nope"><code>plain)
  end
end
