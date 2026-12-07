require "open3"
require "timeout"
require "tempfile"
require "base64"

module AgentRuns
  class Sandbox
    Failure = Class.new(StandardError)
    DEADLINE = 15.minutes
    TOTAL_DEADLINE = BuildImage::BUILD_DEADLINE + DEADLINE
    MAX_FRAME = 32.megabytes
    MAX_PACK = 256.megabytes

    def initialize(run, api_key)
      @run = run
      @token = SecureRandom.hex(32)
      @proxy = DeepseekProxy.new(api_key, @token)
      @name = "meelting-agent-#{run.id}"
      @docker_invoked = false
    end

    def call
      environment = Detect.call(git: @run.repository.git, commit: @run.base_commit)
      image = BuildImage.call(environment)
      Timeout.timeout(DEADLINE) do
        Tempfile.create("meelting-agent-pack", binmode: true) do |pack|
          snapshot(pack)
          execute(pack, image, environment)
        end
      end
    rescue Timeout::Error
      raise Failure, "timeout"
    rescue Errno::ENOENT
      raise Failure, "runner_unavailable"
    rescue JSON::ParserError, EOFError, Errno::EPIPE, ArgumentError
      raise Failure, "runner_protocol"
    ensure
      remove_container if @docker_invoked
    end

    private

    def snapshot(pack)
      with_process("git", "--git-dir=#{@run.repository.git_path}", "pack-objects", "--stdout", "--revs") do |input, output, process|
        input.puts(@run.base_commit)
        input.close
        while (chunk = output.read(64.kilobytes))
          raise Failure, "snapshot_too_large" if pack.pos + chunk.bytesize > MAX_PACK

          pack.write(chunk)
        end
        raise Failure, "snapshot_failed" unless process.value.success?
      end
      pack.rewind
    end

    def execute(pack, image, environment)
      @docker_invoked = true
      with_process(*docker_command(image)) do |input, output, process|
        input.puts({ token: @token, base: @run.base_commit, pack_size: pack.size,
                     prompt: @run.execution_prompt, test_command: @run.test_command, model: DeepseekProxy::MODEL,
                     runtime: environment.runtime_config }.to_json)
        IO.copy_stream(pack, input)
        input.flush

        result = receive_result(input, output)
        raise Failure, "runner_unavailable" unless process.value.success? && result

        result
      end
    end

    def docker_command(image)
      [
        "docker", "run", "--rm", "--interactive", "--init", "--pull=never", "--name", @name,
        "--network=none", "--read-only", "--user=10001:10001", "--cap-drop=ALL", "--security-opt=no-new-privileges",
        "--pids-limit=128", "--memory=1536m", "--memory-swap=1536m", "--cpus=2",
        "--tmpfs", "/work:rw,exec,nosuid,nodev,size=1g,mode=1777",
        "--tmpfs", "/tmp:rw,nosuid,nodev,size=256m", "--log-driver=none",
        image
      ]
    end

    def receive_result(input, output)
      while (line = output.gets(MAX_FRAME + 1))
        raise Failure, "runner_protocol" if line.bytesize > MAX_FRAME || !line.end_with?("\n")

        message = JSON.parse(line)
        case message["type"]
        when "completion"
          input.puts(@proxy.forward(message).to_json)
          input.flush
        when "result"
          return build_result(message)
        else
          raise Failure, "runner_protocol"
        end
      end
    end

    def build_result(message)
      test_exit = message.fetch("test_exit_code")
      agent_ok = message.fetch("agent_ok")
      diff = Base64.strict_decode64(message.fetch("diff"))
      failed = !agent_ok || test_exit != 0
      {
        status: failed ? :failed : :succeeded,
        failure_reason: (!agent_ok ? "agent_failed" : ("tests_failed" if failed)),
        summary: message.fetch("summary").byteslice(0, 32.kilobytes).scrub,
        diff: diff,
        test_output: message.fetch("test_output").byteslice(0, 128.kilobytes).scrub,
        test_exit_code: test_exit
      }
    end

    def with_process(*command)
      Open3.popen2(*command, err: File::NULL) do |input, output, process|
        input.binmode
        output.binmode
        begin
          yield input, output, process
        ensure
          stop_process(process)
        end
      end
    end

    def stop_process(process)
      Process.kill("KILL", process.pid) if process.alive?
    rescue Errno::ESRCH
      nil
    end

    def remove_container
      Timeout.timeout(15.seconds) do
        with_process("docker", "rm", "-f", @name) { |_input, _output, process| process.value }
      end
    rescue Timeout::Error, SystemCallError
      Rails.logger.warn("Could not remove agent container #{@name}")
    end
  end
end
