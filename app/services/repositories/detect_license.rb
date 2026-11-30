module Repositories
  # Detects the license from the best-named license file at the root of the default branch.
  # The repository content is the source of truth; the result is cached by commit SHA, so a
  # push that changes the file is picked up without a hook.
  class DetectLicense
    Result = Data.define(:key, :path) do
      def other?
        key == "other"
      end

      def spdx_id
        metadata.spdx_id unless other?
      end

      def name
        metadata.name
      end

      def description
        metadata.meta.description
      end

      def rules
        %i[permissions conditions limitations].index_with { |group_| metadata.rules.public_send(group_).map(&:tag) }
      end

      private

      def metadata
        Licensee::License.find(key)
      end
    end

    def self.call(repository, sha: repository.head_sha)
      new(repository, sha).call
    end

    def self.best_candidate(entries)
      scored = entries.filter_map do |entry_|
        next unless entry_.type == "blob"
        score = Licensee::ProjectFiles::LicenseFile.name_score(entry_.name)
        [entry_, score] if score.positive?
      end
      scored.min_by { |entry_, score_| [-score_, entry_.name] }&.first
    end

    def self.identify(file, content)
      license = Licensee::ProjectFiles::LicenseFile.new(content, name: file.name).license
      Result.new(key: license.key, path: file.name)
    end

    def initialize(repository, sha)
      @repository = repository
      @sha = sha
    end

    def call
      return unless sha

      attributes = Rails.cache.fetch(["repository_license", repository.id, sha]) { detect(sha) }
      Result.new(**attributes) if attributes
    end

    private

    attr_reader :repository, :sha

    def detect(sha)
      file = self.class.best_candidate(repository.git.ls_tree(sha))
      return unless file

      content = repository.git.cat_blob(file.sha)
      self.class.identify(file, content).to_h
    end
  end
end
