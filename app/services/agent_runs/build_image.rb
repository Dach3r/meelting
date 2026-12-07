require "digest"
require "fileutils"
require "open3"
require "tmpdir"

module AgentRuns
  # Builds the runner image for a detected environment. The tag is derived from the generated
  # Dockerfile, the runner and the dependency manifests, so an existing image is reused as a cache.
  class BuildImage
    REVISION = "1".freeze
    BUILD_DEADLINE = 30.minutes
    BASE_PACKAGES = %w[ca-certificates git libstdc++6 python3].freeze
    NODE_IMAGE = "docker.io/library/node:22-bookworm-slim".freeze
    OPENCODE = "opencode-ai@1.2.27".freeze
    RUNNER = Rails.root.join("docker/agent/run.py")

    def self.call(environment)
      new(environment).call
    end

    attr_reader :dockerfile

    def initialize(environment)
      @environment = environment
      @dockerfile = render
    end

    def call
      tag = "meelting-agent:#{@environment.ecosystem}-#{fingerprint.first(16)}"
      with_lock(tag) { build(tag) unless image?(tag) }
      tag
    end

    private

    def fingerprint
      @fingerprint ||= Digest::SHA256.hexdigest(
        [REVISION, @dockerfile, RUNNER.read, *@environment.files.sort.map { |name, content| [name, content].join("\0") }].join("\0")
      )
    end

    def render
      lines = [
        "# syntax=docker/dockerfile:1",
        "FROM #{@environment.base_image}",
        "USER root",
        "RUN apt-get update -qq && apt-get install --no-install-recommends -y #{packages.join(" ")} && rm -rf /var/lib/apt/lists/*",
        *@environment.prelude
      ]
      lines.push(*node_lines) unless @environment.node_runtime?
      lines << "RUN npm install -g #{OPENCODE} && npm cache clean --force"
      lines.push(*@environment.env.map { |key, value| "ENV #{key}=#{value.to_json}" })
      lines << "COPY deps/ /opt/deps/"
      lines << "WORKDIR /opt/deps"
      lines << "RUN #{@environment.install.join(" && ")}" if @environment.install.any?
      lines << "WORKDIR /work"
      lines << "RUN chmod -R a+rX /opt"
      lines << "ENV HOME=/work/home OPENCODE_DISABLE_AUTOUPDATE=true OPENCODE_DISABLE_MODELS_FETCH=true OPENCODE_DISABLE_DEFAULT_PLUGINS=true"
      lines << "COPY run.py /opt/meelting/run.py"
      lines << "USER 10001:10001"
      lines << %(ENTRYPOINT ["python3", "/opt/meelting/run.py"])
      "#{lines.join("\n")}\n"
    end

    def packages
      (BASE_PACKAGES + @environment.packages + (@environment.services.include?("postgres") ? %w[postgresql] : [])).uniq
    end

    def node_lines
      [
        "COPY --from=#{NODE_IMAGE} /usr/local/bin/node /usr/local/bin/node",
        "COPY --from=#{NODE_IMAGE} /usr/local/lib/node_modules /usr/local/lib/node_modules",
        "RUN ln -sf ../lib/node_modules/npm/bin/npm-cli.js /usr/local/bin/npm && " \
        "ln -sf ../lib/node_modules/npm/bin/npx-cli.js /usr/local/bin/npx"
      ]
    end

    def with_lock(tag)
      lock = File.open(File.join(Dir.tmpdir, "#{tag.tr(":", "-")}.lock"), File::RDWR | File::CREAT, 0o644)
      lock.flock(File::LOCK_EX)
      yield
    ensure
      lock&.close
    end

    def image?(tag)
      system("docker", "image", "inspect", tag, out: File::NULL, err: File::NULL) == true
    end

    def build(tag)
      Dir.mktmpdir("meelting-agent-build") do |context|
        File.write(File.join(context, "Dockerfile"), @dockerfile)
        FileUtils.cp(RUNNER, File.join(context, "run.py"))
        deps = File.join(context, "deps")
        FileUtils.mkdir(deps)
        @environment.files.each { |name, content| File.binwrite(File.join(deps, name), content) }
        docker_build(tag, context)
      end
    end

    def docker_build(tag, context)
      output = status = nil
      Open3.popen2e("docker", "build", "--progress=plain", "--tag", tag, context) do |input, out, process|
        input.close
        begin
          Timeout.timeout(BUILD_DEADLINE) do
            output = out.read
            status = process.value
          end
        ensure
          Process.kill("KILL", process.pid) if process.alive?
        end
      end

      return if status.success?

      Rails.logger.error("Agent image #{tag} failed to build:\n#{output.to_s.last(4000)}")
      raise Sandbox::Failure, "image_build_failed"
    rescue Timeout::Error
      raise Sandbox::Failure, "timeout"
    end
  end
end
