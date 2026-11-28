require "test_helper"

class Molecules::RepositoryHeader::ComponentTest < ViewComponent::TestCase
  test "renders identity, actions, license and labelled placeholder signals" do
    license = Repositories::DetectLicense::Result.new(key: "agpl-3.0", path: "LICENSE")
    node = render_inline(Molecules::RepositoryHeader::Component.new(repository: repositories(:meelting), license: license, signals: Workspace::PlaceholderData.repository_signals))

    assert_equal "Meelting", node.css("h1").text
    assert_equal "m", node.css("[aria-hidden=true]").first.text
    assert_includes node.text, "Privado"
    assert_equal "Asignar issue a un agente", node.css("button[disabled]").text.strip
    assert_equal "LicenciaAGPL-3.0", node.css("#repository_license a").text.strip
    assert_equal "Mirror GitHubal día", node.css("[data-signal=mirror]").text.strip
    assert_equal "Decisiones7", node.css("[data-signal=decisions]").text.strip
    assert_equal "Datos de ejemplo", node.css("#repository_signals_preview").text
  end

  test "omits the description, license and preview label when absent" do
    repository = repositories(:meelting)
    repository.description = ""
    node = render_inline(Molecules::RepositoryHeader::Component.new(repository: repository))

    assert_empty node.css("h1 ~ p, #repository_license, #repository_signals_preview")
  end
end
