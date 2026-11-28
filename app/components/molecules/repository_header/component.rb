module Molecules
  module RepositoryHeader
    class Component < ViewComponent::Base
      DOT_CLASSES = { neutral: "bg-forest-muted", ok: "bg-lime", agent: "bg-info" }.freeze

      def initialize(repository:, license: nil, signals: [], clone_menu: nil)
        @repository = repository
        @license = license
        @signals = signals
        @clone_menu = clone_menu || Molecules::CloneMenu::Component.new(repository: repository)
      end

      private

      attr_reader :repository, :license, :signals, :clone_menu

      def username
        repository.user.username
      end

      def initial
        repository.name.first.downcase
      end

      def license_name
        license.other? ? t("repositories.license.other") : license.spdx_id
      end

      def signal_value(signal)
        signal.count || t("repositories.code.signals.#{signal.key}.value")
      end
    end
  end
end
