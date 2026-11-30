require_relative "boot"

require "rails"
# Pick the frameworks you want:
require "active_model/railtie"
require "active_job/railtie"
require "active_record/railtie"
require "active_storage/engine"
require "action_controller/railtie"
require "action_mailer/railtie"
require "action_mailbox/engine"
require "action_text/engine"
require "action_view/railtie"
require "action_cable/engine"
# require "rails/test_unit/railtie"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module Meelting
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 8.1

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    config.autoload_lib(ignore: %w[assets tasks])

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    # config.time_zone = "Central Time (US & Canada)"
    # config.eager_load_paths << Rails.root.join("extras")

    config.i18n.load_path += Dir[Rails.root.join("config/locales/**/*.yml")]
    config.i18n.available_locales = %i[en es]
    config.i18n.default_locale = :en
    config.i18n.fallbacks = [:en]

    public_exceptions = ActionDispatch::PublicExceptions.new(Rails.root.join("public"))
    config.exceptions_app = lambda do |env|
      locale = env["meelting.locale"] || Rack::Request.new(env).cookies["locale"]
      locale = locale.presence_in(I18n.available_locales.map(&:to_s)) || I18n.default_locale
      I18n.with_locale(locale) { public_exceptions.call(env) }
    end

    # Don't generate system test files.
    config.generators.system_tests = nil

    config.active_record.encryption.primary_key = ENV["ACTIVE_RECORD_ENCRYPTION_PRIMARY_KEY"]
    config.active_record.encryption.deterministic_key = ENV["ACTIVE_RECORD_ENCRYPTION_DETERMINISTIC_KEY"]
    config.active_record.encryption.key_derivation_salt = ENV["ACTIVE_RECORD_ENCRYPTION_KEY_DERIVATION_SALT"]

    config.x.ssh_user = ENV["MEELTING_SSH_USER"].presence || "git"
    config.x.ssh_host = ENV["MEELTING_SSH_HOST"].to_s.strip.presence
    config.x.ssh_port = Integer(ENV["MEELTING_SSH_PORT"].presence || "2222", 10) if config.x.ssh_host
    config.x.git_root = Pathname(ENV["MEELTING_GIT_ROOT"].presence || Rails.root.join("storage/repositories"))
    config.x.git_committer = {
      name: ENV["MEELTING_COMMITTER_NAME"].presence || "Meelting",
      email: ENV["MEELTING_COMMITTER_EMAIL"].presence || "noreply@#{ENV["APP_HOST"].presence || "localhost"}"
    }
  end
end
