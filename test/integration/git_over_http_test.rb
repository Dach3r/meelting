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

  %w[main legacy/stable].each do |branch|
    test "uses #{branch} as the default after the first push and clones it back" do
      with_git_root do
        repository = repositories(:meelting)
        Repository::Git.new(repository.git_path).init_bare(default_branch: "main")

        Dir.mktmpdir do |dir_|
          work = File.join(dir_, "work")
          git!("init", "-q", "-b", branch, work)
          File.write(File.join(work, "README.md"), "hello\n")
          git!("-C", work, "add", "README.md")
          git!("-C", work, "-c", "user.name=Ada", "-c", "user.email=ada@example.com", "commit", "-q", "-m", "First")
          git!("-C", work, "push", "-q", remote_url("mlt_fixture_git"), branch)

          assert repository.reload.pushed?
          assert repository.initialized?
          assert_equal branch, repository.default_branch

          git!("-C", work, "push", "-q", remote_url("mlt_fixture_git"), "HEAD:refs/heads/aaa")
          assert_equal branch, repository.reload.default_branch

          clone = File.join(dir_, "clone")
          git!("clone", "-q", remote_url("mlt_fixture_git"), clone)
          assert_equal "ref: refs/heads/#{branch}\n", File.read(File.join(clone, ".git", "HEAD"))
          assert_equal "hello\n", File.read(File.join(clone, "README.md"))
        end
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

  test "keeps internal pull request merge references out of Git transport" do
    with_git_root do
      repository = repositories(:meelting)
      create_bare_repository(repository)
      ref = "#{Repository::Git::PULL_REQUEST_REFS}#{SecureRandom.uuid}"
      repository.git.create_ref(ref, repository.head_sha)

      Dir.mktmpdir do |dir_|
        remote = remote_url("mlt_fixture_git")
        git!("clone", "-q", remote, dir_)
        assert_not git("ls-remote", "--exit-code", remote, ref)
        assert_not git("-C", dir_, "push", "-q", remote, ":#{ref}")
        assert_not git("-C", dir_, "push", "-q", remote, "HEAD:#{ref}-other")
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
