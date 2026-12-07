require "test_helper"

class AgentRuns::BuildImageTest < ActiveSupport::TestCase
  test "renders a Ruby image with PostgreSQL, bundled gems and the unprivileged runner user" do
    environment = AgentRuns::Environment.new(
      ecosystem: "ruby",
      base_image: "docker.io/library/ruby:4.0.10-slim-bookworm",
      packages: %w[libyaml-dev],
      env: { "BUNDLE_PATH" => "/usr/local/bundle" },
      install: ["bundle install --jobs 4 --retry 3"],
      files: { "Gemfile" => "source 'https://rubygems.org'\n" },
      services: ["postgres"]
    )
    dockerfile = AgentRuns::BuildImage.new(environment).dockerfile

    assert_includes dockerfile, "FROM docker.io/library/ruby:4.0.10-slim-bookworm"
    assert_match(/apt-get install .* postgresql( |$)/, dockerfile)
    assert_includes dockerfile, %(ENV BUNDLE_PATH="/usr/local/bundle")
    assert_includes dockerfile, "RUN bundle install --jobs 4 --retry 3"
    assert_includes dockerfile, "COPY --from=docker.io/library/node:22-bookworm-slim /usr/local/bin/node"
    assert_includes dockerfile, "USER 10001:10001"
    assert_operator dockerfile.index("ENV HOME="), :>, dockerfile.index("RUN bundle install")
  end

  test "does not copy Node into images that already provide it" do
    environment = AgentRuns::Environment.new(ecosystem: "generic", base_image: "docker.io/library/node:22-bookworm-slim")
    dockerfile = AgentRuns::BuildImage.new(environment).dockerfile

    refute_includes dockerfile, "COPY --from="
    assert_includes dockerfile, "RUN npm install -g opencode-ai@1.2.27"
  end

  test "quotes environment values and keeps repository text out of instructions" do
    environment = AgentRuns::Environment.new(
      ecosystem: "python", base_image: "docker.io/library/python:3.12-slim-bookworm",
      env: { "PATH" => "/opt/venv/bin:$PATH" }
    )
    dockerfile = AgentRuns::BuildImage.new(environment).dockerfile

    assert_includes dockerfile, %(ENV PATH="/opt/venv/bin:$PATH")
    assert_includes dockerfile, "COPY deps/ /opt/deps/"
  end
end
