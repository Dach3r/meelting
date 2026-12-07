module AgentRuns
  module Ecosystems
    class Python < Base
      DEFAULT = "3.12".freeze
      MANIFESTS = %w[uv.lock pyproject.toml requirements.txt].freeze

      def self.detect(source)
        return unless %w[requirements.txt pyproject.toml].any? { |name| source.has?(name) }

        pyproject = source.read("pyproject.toml").to_s
        requested = source.read(".python-version").to_s.lines.first.to_s.strip.presence ||
                    pyproject[/requires-python\s*=\s*["'][>=~^]*\s*(\d+(?:\.\d+)*)/, 1]
        text = MANIFESTS.map { |name| source.read(name).to_s }.join("\n")

        Environment.new(
          ecosystem: "python",
          base_image: "docker.io/library/python:#{version(requested, DEFAULT)}-slim-bookworm",
          packages: %w[libpq-dev],
          env: { "PATH" => "/opt/venv/bin:$PATH" },
          install: install_commands(source),
          files: manifests(source, MANIFESTS),
          services: services_for(text.match?(/psycopg|asyncpg/i))
        )
      end

      def self.install_commands(source)
        venv = ["python3 -m venv /opt/venv", "/opt/venv/bin/pip install --no-cache-dir uv"]
        if source.has?("uv.lock")
          venv + ["/opt/venv/bin/uv export --frozen --no-hashes --no-emit-project -o /tmp/requirements.txt",
                  "/opt/venv/bin/pip install --no-cache-dir -r /tmp/requirements.txt"]
        elsif source.has?("requirements.txt")
          ["python3 -m venv /opt/venv", "/opt/venv/bin/pip install --no-cache-dir -r requirements.txt"]
        else
          venv + ["/opt/venv/bin/uv export --no-hashes --no-emit-project -o /tmp/requirements.txt",
                  "/opt/venv/bin/pip install --no-cache-dir -r /tmp/requirements.txt"]
        end
      end
    end
  end
end
