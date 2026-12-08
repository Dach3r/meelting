class User < ApplicationRecord
  BLOCKED_USERNAMES = File.readlines(Rails.root.join("config/blocked_usernames.txt"), chomp: true, encoding: "UTF-8").to_set.freeze

  has_secure_password

  enum :theme, { system: "system", light: "light", dark: "dark" }, default: :system, prefix: true, validate: true
  enum :profile_visibility, { public: "public", private: "private" }, default: :public, prefix: true, validate: true
  enum :zoom, { "80" => "80", "90" => "90", "100" => "100", "110" => "110", "120" => "120" }, default: "100", prefix: true, validate: true

  belongs_to :language
  belongs_to :country, optional: true

  has_many :sessions, dependent: :destroy
  has_many :ssh_keys, dependent: :destroy
  has_many :access_tokens, dependent: :destroy
  has_many :tasks, dependent: :destroy
  has_many :repositories, dependent: :destroy
  has_many :labels, dependent: :destroy
  has_many :account_agents, dependent: :destroy
  has_many :agents, through: :account_agents
  has_many :task_comments, dependent: :destroy
  has_many :provider_credentials, dependent: :destroy

  normalizes :username, with: ->(username_) { username_.strip }
  normalizes :email_address, with: ->(email_address_) { email_address_.strip.downcase }
  normalizes :first_name, :last_name, with: ->(name_) { name_.strip }
  normalizes :bio, :job_title, with: ->(text_) { text_.strip.presence }
  normalizes :time_zone, with: ->(identifier) { identifier.strip.presence }

  validates :first_name, :last_name, presence: true
  validates :password, length: { minimum: 8 }, allow_nil: true
  validates :email_address, presence: true, uniqueness: true, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :username, presence: true, uniqueness: true, length: { in: 3..39 }, format: { with: /\A[a-z][a-z0-9_]*\z/ }
  validates :username, exclusion: { in: BLOCKED_USERNAMES }, if: :will_save_change_to_username?
  validates :bio, length: { maximum: 160 }
  validates :time_zone, inclusion: { in: ->(_user) { TZInfo::Timezone.all_identifiers } }, allow_nil: true
  validates :country, presence: true, if: :country_id?

  def self.username_errors(username)
    new(username: username).tap(&:valid?).errors[:username]
  end

  def full_name
    "#{first_name} #{last_name}"
  end

  def repositories_visible_to(viewer)
    viewer == self ? repositories.active : repositories.active.visibility_public
  end

  def initials
    "#{first_name[0]}#{last_name[0]}".upcase
  end
end
