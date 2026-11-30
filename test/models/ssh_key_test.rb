require "test_helper"
require "open3"

class SshKeyTest < ActiveSupport::TestCase
  %w[ed25519 ecdsa rsa].each do |algorithm|
    test "stores the canonical #{algorithm} key and OpenSSH fingerprint" do
      Dir.mktmpdir do |dir|
        path = File.join(dir, "key")
        assert system("ssh-keygen", "-q", "-t", algorithm, "-N", "", "-f", path)
        public_key = File.read(path + ".pub")
        expected, _, status = Open3.capture3("ssh-keygen", "-l", "-E", "sha256", "-f", path + ".pub")
        assert status.success?

        key = users(:one).ssh_keys.create!(name: "Work", public_key: public_key)
        assert_equal expected.split[1], key.fingerprint
        assert_equal public_key.split.first(2).join(" "), key.public_key

        assert_raises(ActiveRecord::RecordNotUnique) do
          SshKey.transaction(requires_new: true) do
            SshKey.insert_all!([key.attributes.except("id").merge("user_id" => users(:two).id)])
          end
        end
      end
    end
  end
end
