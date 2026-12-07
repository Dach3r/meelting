module AgentRuns
  module Ecosystems
    class Php < Base
      DEFAULT = "8.3".freeze

      def self.detect(source)
        return unless source.has?("composer.json")

        composer = json_object(source.read("composer.json"))
        return unless composer

        postgres = source.read("composer.json").to_s.match?(/pgsql|postgres/i)
        version_constraint = composer.dig("require", "php").to_s[/(\d+\.\d+)/, 1]

        Environment.new(
          ecosystem: "php",
          base_image: "docker.io/library/php:#{version(version_constraint, DEFAULT)}-cli-bookworm",
          packages: %w[unzip] + (postgres ? %w[libpq-dev] : []),
          prelude: ["COPY --from=docker.io/library/composer:2 /usr/bin/composer /usr/local/bin/composer"] +
                   (postgres ? ["RUN docker-php-ext-install pdo_pgsql"] : []),
          env: { "COMPOSER_ALLOW_SUPERUSER" => "1" },
          install: ["composer install --no-interaction --no-scripts --no-progress --prefer-dist"],
          files: manifests(source, %w[composer.json composer.lock]),
          seeds: { "/opt/deps/vendor" => "/work/repo/vendor" },
          services: services_for(postgres),
          setup: ["composer dump-autoload --no-scripts --no-interaction"]
        )
      end
    end
  end
end
