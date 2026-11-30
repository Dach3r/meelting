module GitTestHelper
  def with_git_root
    Dir.mktmpdir do |dir_|
      original = Rails.configuration.x.git_root
      Rails.configuration.x.git_root = Pathname(dir_)
      yield Pathname(dir_)
    ensure
      Rails.configuration.x.git_root = original
    end
  end

  def create_bare_repository(repository, files: {}, symlinks: {}, branch: repository.default_branch)
    Dir.mktmpdir do |work_|
      git = ->(*args_) { system("git", "-C", work_, *args_, exception: true, out: File::NULL, err: File::NULL) }
      git.call("init", "-q", "-b", branch)
      files.each do |path_, content_|
        FileUtils.mkdir_p(File.dirname(File.join(work_, path_)))
        File.binwrite(File.join(work_, path_), content_)
      end
      symlinks.each do |path_, target_|
        FileUtils.mkdir_p(File.dirname(File.join(work_, path_)))
        File.symlink(target_, File.join(work_, path_))
      end
      git.call("add", "-A")
      git.call("-c", "user.name=Test", "-c", "user.email=test@example.com", "commit", "-q", "--allow-empty", "-m", "Initial commit")
      system("git", "clone", "-q", "--bare", work_, repository.git_path.to_s, exception: true, out: File::NULL, err: File::NULL)
    end
  end

  def push_commit(repository, files:, message:, branch: repository.default_branch)
    Dir.mktmpdir do |work_|
      git = ->(*args_) { system("git", "-C", work_, *args_, exception: true, out: File::NULL, err: File::NULL) }
      system("git", "clone", "-q", "-b", branch, repository.git_path.to_s, work_, exception: true, out: File::NULL, err: File::NULL)
      files.each do |path_, content_|
        FileUtils.mkdir_p(File.dirname(File.join(work_, path_)))
        File.binwrite(File.join(work_, path_), content_)
      end
      git.call("add", "-A")
      git.call("-c", "user.name=Test", "-c", "user.email=test@example.com", "commit", "-q", "-m", message)
      git.call("push", "-q", "origin", branch)
    end
  end
end
