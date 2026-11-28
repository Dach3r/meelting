require "test_helper"
require "puma"
require "puma/server"

# Drives the real git client against the app served by an in-process Puma server.
class GitOverHttpTest < ActionDispatch::IntegrationTest
  setup do
    @server = Puma::Server.new(Rails.application, nil, min_threads: 0, max_threads: 4)
    @port = @server.add_tcp_listener("127.0.0.1", 0).addr[1]
    @server.run
  end

  teardown { @server.stop(true) }

  test "pushes to an empty repository, marks it pushed and clones it back" do
    with_git_root do
      repository = repositories(:meelting)
      Repository::Git.new(repository.git_path).init_bare(default_branch: "main")

      Dir.mktmpdir do |dir_|
        work = File.join(dir_, "work")
        git!("init", "-q", "-b", "main", work)
        File.write(File.join(work, "README.md"), "hello\n")
        git!("-C", work, "add", "README.md")
        git!("-C", work, "-c", "user.name=Ada", "-c", "user.email=ada@example.com", "commit", "-q", "-m", "First")
        git!("-C", work, "push", "-q", remote_url("mlt_fixture_git"), "main")

        assert repository.reload.pushed?
        assert repository.initialized?

        clone = File.join(dir_, "clone")
        git!("clone", "-q", remote_url("mlt_fixture_git"), clone)
        assert_equal "hello\n", File.read(File.join(clone, "README.md"))
      end
    end
  end

  test "refuses a push with a read-only token" do
    with_git_root do
      repository = repositories(:meelting)
      create_bare_repository(repository)
      users(:one).access_tokens.create!(name: "Read", scopes: %w[git_read]).then { @read_token = it.plain_token }

      Dir.mktmpdir do |dir_|
        clone = File.join(dir_, "clone")
        git!("clone", "-q", remote_url(@read_token), clone)
        git!("-C", clone, "-c", "user.name=Ada", "-c", "user.email=ada@example.com", "commit", "-q", "--allow-empty", "-m", "Second")

        assert_not git("-C", clone, "push", "-q", remote_url(@read_token), "main")
        assert_not repository.reload.pushed?
      end
    end
  end

  private

  def remote_url(token)
    "http://ada:#{token}@127.0.0.1:#{@port}/ada/meelting.git"
  end

  def git!(*args)
    assert git(*args), "git #{args.join(" ")} failed"
  end

  def git(*args)
    env = { "GIT_TERMINAL_PROMPT" => "0", "GIT_CONFIG_NOSYSTEM" => "1", "GIT_CONFIG_GLOBAL" => File::NULL }
    system(env, "git", "-c", "credential.helper=", *args, out: File::NULL, err: File::NULL)
  end
end
