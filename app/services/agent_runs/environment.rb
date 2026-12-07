module AgentRuns
  # Toolchain and dependency plan detected from a repository's pinned commit.
  #   files:    root-level manifests and lockfiles installed at image build time
  #   install:  shell commands run in /opt/deps during the build (no repository code is mounted)
  #   links:    repository path => dependency path under /opt/deps, linked at run time
  #   seeds:    absolute source => absolute target, copied at run time when the target must be writable
  #   services: runtime services started inside the container (only "postgres")
  #   setup:    commands run in the repository before the test command
  Environment = Data.define(:ecosystem, :base_image, :packages, :prelude, :env, :install, :files, :links, :seeds, :services, :setup) do
    def initialize(ecosystem:, base_image:, packages: [], prelude: [], env: {}, install: [], files: {}, links: {}, seeds: {}, services: [], setup: [])
      super
    end

    def node_runtime?
      base_image.start_with?("docker.io/library/node:")
    end

    def runtime_config
      { "links" => links, "seeds" => seeds, "services" => services, "setup" => setup }
    end
  end
end
