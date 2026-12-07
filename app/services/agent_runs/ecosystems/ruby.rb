module AgentRuns
  module Ecosystems
    class Ruby < Base
      DEFAULT = "4.0.10".freeze

      def self.detect(source)
        return unless source.has?("Gemfile")

        gemfile = source.read("Gemfile").to_s
        lock = source.read("Gemfile.lock").to_s
        requested = source.read(".ruby-version").to_s.strip.delete_prefix("ruby-").presence ||
                    gemfile[/^ruby\s+["']([^"']+)["']/, 1]
        postgres = lock.match?(/^\s{4}pg \(/) || gemfile.match?(/gem\s+["']pg["']/) ||
                   source.read("config/database.yml").to_s.include?("postgresql")
        setup = source.has?("bin/rails") && source.has?("config/database.yml") ? ["bin/rails db:prepare"] : []

        Environment.new(
          ecosystem: "ruby",
          base_image: "docker.io/library/ruby:#{version(requested, DEFAULT)}-slim-bookworm",
          packages: %w[build-essential libyaml-dev pkg-config] + (postgres ? %w[libpq-dev] : []),
          env: { "BUNDLE_PATH" => "/usr/local/bundle", "BUNDLE_WITHOUT" => "development", "RAILS_ENV" => "test" },
          install: ["bundle install --jobs 4 --retry 3"],
          files: manifests(source, %w[Gemfile Gemfile.lock]),
          services: services_for(postgres),
          setup: setup
        )
      end
    end
  end
end
