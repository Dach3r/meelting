module AgentRuns
  module Ecosystems
    class Elixir < Base
      DEFAULT = "1.17.3-otp-27".freeze

      def self.detect(source)
        return unless source.has?("mix.exs")

        tools = source.read(".tool-versions").to_s
        elixir = tools[/^elixir\s+(\S+)/, 1]
        otp = tools[/^erlang\s+(\d+)/, 1]
        requested = elixir && otp && !elixir.include?("-otp-") ? "#{elixir}-otp-#{otp}" : elixir
        lock = source.read("mix.lock").to_s
        postgres = lock.include?('"postgrex"') || source.read("mix.exs").to_s.include?("postgrex")
        setup = lock.include?('"ecto_sql"') && postgres ? ["MIX_ENV=test mix ecto.create --quiet", "MIX_ENV=test mix ecto.migrate --quiet"] : []

        Environment.new(
          ecosystem: "elixir",
          base_image: "docker.io/library/elixir:#{tag(requested, DEFAULT)}",
          env: { "MIX_HOME" => "/opt/mix", "HEX_HOME" => "/opt/hex" },
          install: ["mix local.hex --force", "mix local.rebar --force", "mix deps.get"],
          files: manifests(source, %w[mix.exs mix.lock]),
          links: { "deps" => "/opt/deps/deps" },
          services: services_for(postgres),
          setup: setup
        )
      end
    end
  end
end
