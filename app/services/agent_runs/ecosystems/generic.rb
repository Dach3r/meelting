module AgentRuns
  module Ecosystems
    # Fallback for repositories without a recognized toolchain: the runner and OpenCode only.
    class Generic < Base
      def self.detect(_source)
        Environment.new(ecosystem: "generic", base_image: "docker.io/library/node:22-bookworm-slim")
      end
    end
  end
end
