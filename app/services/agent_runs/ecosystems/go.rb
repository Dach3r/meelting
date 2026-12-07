module AgentRuns
  module Ecosystems
    class Go < Base
      DEFAULT = "1.23".freeze

      def self.detect(source)
        return unless source.has?("go.mod")

        Environment.new(
          ecosystem: "go",
          base_image: "docker.io/library/golang:#{version(source.read("go.mod").to_s[/^go\s+(\d+(?:\.\d+)*)/, 1], DEFAULT)}-bookworm",
          env: { "GOMODCACHE" => "/opt/gomod", "GOCACHE" => "/tmp/go-build", "GOFLAGS" => "-mod=readonly", "GOPROXY" => "off" },
          install: ["GOPROXY=https://proxy.golang.org GOSUMDB=off go mod download"],
          files: manifests(source, %w[go.mod go.sum])
        )
      end
    end
  end
end
