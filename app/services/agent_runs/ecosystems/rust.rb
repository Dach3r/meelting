module AgentRuns
  module Ecosystems
    class Rust < Base
      def self.detect(source)
        return unless source.has?("Cargo.toml")

        toolchain = source.read("rust-toolchain.toml").to_s[/channel\s*=\s*"([^"]+)"/, 1] ||
                    source.read("rust-toolchain").to_s.strip.presence
        fetch = source.has?("Cargo.lock") ? "cargo fetch --locked" : "cargo fetch"

        Environment.new(
          ecosystem: "rust",
          base_image: "docker.io/library/rust:#{tag(toolchain, "stable")}-bookworm",
          packages: %w[pkg-config libssl-dev],
          env: { "CARGO_HOME" => "/work/cargo", "CARGO_NET_OFFLINE" => "true" },
          install: ["CARGO_HOME=/opt/cargo #{fetch}"],
          files: manifests(source, %w[Cargo.toml Cargo.lock]),
          seeds: { "/opt/cargo" => "/work/cargo" },
          services: services_for(source.read("Cargo.toml").to_s.match?(/postgres/i))
        )
      end
    end
  end
end
