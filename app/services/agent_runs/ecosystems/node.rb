module AgentRuns
  module Ecosystems
    class Node < Base
      DEFAULT_MAJOR = "22".freeze
      LOCKFILES = { "npm" => "package-lock.json", "pnpm" => "pnpm-lock.yaml", "yarn" => "yarn.lock" }.freeze

      def self.detect(source)
        return unless source.has?("package.json")

        package = json_object(source.read("package.json"))
        return unless package

        manager, requested = package_manager(package.fetch("packageManager", "").to_s, source)
        lock = LOCKFILES.fetch(manager)
        major = node_major(source, package)
        dependencies = package.values_at("dependencies", "devDependencies").compact.flat_map(&:keys)

        Environment.new(
          ecosystem: "node",
          base_image: "docker.io/library/node:#{major}-bookworm-slim",
          install: install_commands(manager, requested, source.has?(lock)),
          files: manifests(source, ["package.json", lock]),
          links: { "node_modules" => "/opt/deps/node_modules" },
          services: services_for(dependencies.any? { |name| %w[pg postgres].include?(name) })
        )
      end

      def self.package_manager(declared, source)
        if (match = declared.match(/\A(npm|pnpm|yarn)@(\d+(?:\.\d+){0,2})/))
          return [match[1], match[2]]
        end

        manager = LOCKFILES.keys.find { |name| source.has?(LOCKFILES[name]) } || "npm"
        [manager, nil]
      end

      def self.node_major(source, package)
        requested = source.read(".nvmrc").to_s.strip.presence || source.read(".node-version").to_s.strip
        requested = requested.delete_prefix("v")[/\A\d+/]
        requested ||= package.dig("engines", "node").to_s[/\d+/]
        version(requested, DEFAULT_MAJOR).split(".").first
      end

      def self.install_commands(manager, requested, locked)
        case manager
        when "pnpm"
          ["npm install -g pnpm@#{requested || "9"}",
           "pnpm install --frozen-lockfile --ignore-scripts"]
        when "yarn"
          major = (requested || "1").to_i
          ["npm install -g yarn@#{requested || "1"}",
           major >= 2 ? "yarn install --immutable --mode=skip-build" : "yarn install --frozen-lockfile --ignore-scripts"]
        else
          ["npm #{locked ? "ci" : "install"} --ignore-scripts --no-audit --no-fund"]
        end
      end
    end
  end
end
