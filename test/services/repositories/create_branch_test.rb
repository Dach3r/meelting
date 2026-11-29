require "test_helper"

class Repositories::CreateBranchTest < ActiveSupport::TestCase
  test "creates a branch at the commit of a branch or tag" do
    with_git_root do
      repository = repositories(:meelting)
      create_bare_repository(repository, files: { "README.md" => "# Meelting\n" })
      repository.git.create_ref("refs/tags/v1", repository.head_sha)

      result = Repositories::CreateBranch.call(repository, name: " from-tag ", from: "v1")

      assert result.success?
      assert_equal "from-tag", result.name
      assert_equal repository.head_sha, repository.git.resolve("from-tag")
    end
  end

  test "refuses invalid names, existing branches and missing sources" do
    with_git_root do
      repository = repositories(:meelting)
      create_bare_repository(repository, files: { "README.md" => "# Meelting\n" })

      assert_equal :invalid, Repositories::CreateBranch.call(repository, name: "bad..name", from: "main").error
      assert_equal :taken, Repositories::CreateBranch.call(repository, name: "main", from: "main").error
      assert_equal :missing_source, Repositories::CreateBranch.call(repository, name: "feature", from: "gone").error
      assert_nil repository.git.resolve("feature")
    end
  end
end
