require "set"

module AgentRuns
  # Chooses the toolchain for a pinned commit from its root-level manifests. The first match wins.
  class Detect
    ECOSYSTEMS = [
      Ecosystems::Ruby, Ecosystems::Python, Ecosystems::Node, Ecosystems::Go,
      Ecosystems::Rust, Ecosystems::Elixir, Ecosystems::Php
    ].freeze
    MAX_FILE = 1.megabyte

    class Source
      attr_reader :git, :commit

      def initialize(git, commit)
        @git = git
        @commit = commit
      end

      def has?(path)
        paths.include?(path)
      end

      def read(path)
        git.blob_at(commit, path, max_bytes: MAX_FILE) if has?(path)
      end

      private

      def paths
        @paths ||= git.paths(commit).to_set
      end
    end

    def self.call(git:, commit:)
      source = Source.new(git, commit)
      ECOSYSTEMS.lazy.filter_map { |ecosystem| ecosystem.detect(source) }.first || Ecosystems::Generic.detect(source)
    end
  end
end
