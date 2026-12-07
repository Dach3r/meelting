require "test_helper"

class AgentRuns::DetectTest < ActiveSupport::TestCase
  FakeGit = Struct.new(:files) do
    def paths(_commit)
      files.keys
    end

    def blob_at(_commit, path, max_bytes: nil)
      files[path]
    end
  end

  def detect(files)
    AgentRuns::Detect.call(git: FakeGit.new(files), commit: "a" * 40)
  end

  test "detects Ruby from the version file and enables PostgreSQL when the lockfile uses pg" do
    environment = detect(
      "Gemfile" => %(source "https://rubygems.org"\nruby "3.3.1"\n),
      ".ruby-version" => "4.0.10\n",
      "Gemfile.lock" => "GEM\n  specs:\n    pg (1.5.9)\n",
      "config/database.yml" => "development:\n  adapter: postgresql\n",
      "bin/rails" => ""
    )

    assert_equal "ruby", environment.ecosystem
    assert_equal "docker.io/library/ruby:4.0.10-slim-bookworm", environment.base_image
    assert_equal ["postgres"], environment.services
    assert_equal ["bin/rails db:prepare"], environment.setup
    assert_equal "development", environment.env["BUNDLE_WITHOUT"]
    assert_equal ["Gemfile", "Gemfile.lock"], environment.files.keys
  end

  test "falls back to the Gemfile ruby version and the default when neither is declared" do
    assert_equal "docker.io/library/ruby:3.3.1-slim-bookworm",
                 detect("Gemfile" => %(ruby "3.3.1"\n)).base_image
    assert_equal "docker.io/library/ruby:4.0.10-slim-bookworm", detect("Gemfile" => "").base_image
  end

  test "rejects version values that are not plain versions" do
    environment = detect("Gemfile" => "", ".ruby-version" => "4.0.10 && rm -rf /\n")

    assert_equal "docker.io/library/ruby:4.0.10-slim-bookworm", environment.base_image
  end

  test "detects Python with uv and PostgreSQL drivers" do
    environment = detect(
      "pyproject.toml" => %(requires-python = ">=3.11"\ndependencies = ["psycopg"]\n),
      "uv.lock" => "version = 1\n"
    )

    assert_equal "docker.io/library/python:3.11-slim-bookworm", environment.base_image
    assert_equal ["postgres"], environment.services
    assert_includes environment.install.last, "pip install --no-cache-dir -r /tmp/requirements.txt"
    assert_includes environment.install.join("\n"), "uv export --frozen"
    assert_equal "/opt/venv/bin:$PATH", environment.env["PATH"]
  end

  test "detects Node from the package manager field and copies the pnpm lockfile" do
    environment = detect(
      "package.json" => %({"packageManager": "pnpm@9.1.0", "engines": {"node": ">=20"}}),
      "pnpm-lock.yaml" => "lockfileVersion: '9.0'\n"
    )

    assert_equal "docker.io/library/node:20-bookworm-slim", environment.base_image
    assert_equal ["npm install -g pnpm@9.1.0", "pnpm install --frozen-lockfile --ignore-scripts"], environment.install
    assert_equal({ "node_modules" => "/opt/deps/node_modules" }, environment.links)
    assert_equal ["package.json", "pnpm-lock.yaml"], environment.files.keys
  end

  test "uses npm ci when a package-lock exists and reads PostgreSQL from dependencies" do
    environment = detect(
      "package.json" => %({"dependencies": {"pg": "8.0.0"}}),
      "package-lock.json" => "{}"
    )

    assert_equal "docker.io/library/node:22-bookworm-slim", environment.base_image
    assert_equal ["npm ci --ignore-scripts --no-audit --no-fund"], environment.install
    assert_equal ["postgres"], environment.services
  end

  test "treats an invalid package.json as an unknown toolchain" do
    assert_equal "generic", detect("package.json" => "{not json").ecosystem
  end

  test "detects Go from the go directive" do
    environment = detect("go.mod" => "module example\n\ngo 1.22.5\n", "go.sum" => "")

    assert_equal "docker.io/library/golang:1.22.5-bookworm", environment.base_image
    assert_equal "/opt/gomod", environment.env["GOMODCACHE"]
    assert_equal ["go.mod", "go.sum"], environment.files.keys
  end

  test "detects Rust from the toolchain file and seeds the cargo cache into the work directory" do
    environment = detect(
      "Cargo.toml" => "[package]\nname = \"app\"\n",
      "Cargo.lock" => "",
      "rust-toolchain.toml" => %(channel = "1.80.0"\n)
    )

    assert_equal "docker.io/library/rust:1.80.0-bookworm", environment.base_image
    assert_equal ["CARGO_HOME=/opt/cargo cargo fetch --locked"], environment.install
    assert_equal({ "/opt/cargo" => "/work/cargo" }, environment.seeds)
  end

  test "detects Elixir from tool versions and enables PostgreSQL through postgrex" do
    environment = detect(
      "mix.exs" => "defp deps, do: [{:postgrex, \"~> 0.17\"}]\n",
      "mix.lock" => %("postgrex": {:hex, :postgrex}\n),
      ".tool-versions" => "elixir 1.16.2\nerlang 26.2.5\n"
    )

    assert_equal "docker.io/library/elixir:1.16.2-otp-26", environment.base_image
    assert_equal ["postgres"], environment.services
    assert_equal({ "deps" => "/opt/deps/deps" }, environment.links)
  end

  test "detects PHP from the composer constraint and copies vendor into the repository" do
    environment = detect(
      "composer.json" => %({"require": {"php": "^8.2", "ext-pdo_pgsql": "*"}}),
      "composer.lock" => "{}"
    )

    assert_equal "docker.io/library/php:8.2-cli-bookworm", environment.base_image
    assert_equal({ "/opt/deps/vendor" => "/work/repo/vendor" }, environment.seeds)
    assert_equal ["postgres"], environment.services
    assert_equal ["composer dump-autoload --no-scripts --no-interaction"], environment.setup
  end

  test "uses the generic runner when no toolchain is recognized" do
    environment = detect("README.md" => "docs")

    assert_equal "generic", environment.ecosystem
    assert_equal "docker.io/library/node:22-bookworm-slim", environment.base_image
    assert environment.node_runtime?
    assert_empty environment.files
  end
end
