require "base64"
require "open3"

class SshKey < ApplicationRecord
  PUBLIC_KEY = /\A(ssh-ed25519|ecdsa-sha2-nistp(?:256|384|521)|ssh-rsa)[ \t]+([A-Za-z0-9+\/]+={0,2})(?:[ \t]+[^\r\n]*)?\z/
  FINGERPRINT = /\ASHA256:[A-Za-z0-9+\/]{43}\z/

  belongs_to :user

  normalizes :name, with: ->(name) { name.strip }

  validates :name, presence: true, length: { maximum: 100 }
  validate :identify_public_key, if: -> { new_record? || will_save_change_to_public_key? }
  validates :fingerprint, uniqueness: true, allow_nil: true

  private

  def identify_public_key
    self.fingerprint = nil
    match = PUBLIC_KEY.match(public_key.to_s.strip) if public_key.to_s.bytesize <= 16.kilobytes
    if match
      algorithm, encoded = match.captures
      blob = Base64.strict_decode64(encoded)
      if blob.start_with?([algorithm.bytesize].pack("N") + algorithm)
        canonical = "#{algorithm} #{encoded}"
        out, _, status = Open3.capture3("ssh-keygen", "-l", "-E", "sha256", "-f", "-", stdin_data: "#{canonical}\n")
        if status.success? && FINGERPRINT.match?(out.split[1])
          self.public_key = canonical
          self.fingerprint = out.split[1]
          return
        end
      end
    end

    errors.add(:public_key, :invalid)
  rescue ArgumentError
    errors.add(:public_key, :invalid)
  end
end
