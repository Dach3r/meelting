module Organisms
  module FileEditor
    class Component < ViewComponent::Base
      def initialize(repository:, branch:, form:)
        @repository = repository
        @branch = branch
        @form = form
      end

      private

      attr_reader :repository, :branch, :form

      def owner
        repository.user.username
      end

      def new_file?
        form[:original_path].blank?
      end

      def submit_url
        return helpers.repository_new_file_path(owner, repository.slug, ref: branch) if new_file?

        helpers.repository_edit_file_path(owner, repository.slug, form[:original_path], ref: branch)
      end

      def cancel_url
        return helpers.repository_code_path(repository, ref: branch) if new_file?

        helpers.repository_file_path(repository, form[:original_path], ref: branch)
      end

      def preview_url
        helpers.repository_file_edit_preview_path(owner, repository.slug, ref: branch)
      end

      def directory
        dir = form[:path].to_s.rpartition("/").first
        dir.empty? ? "" : "#{dir}/"
      end

      def directory_segments
        directory.split("/")
      end

      def file_name
        form[:path].to_s.rpartition("/").last
      end

      def markdown?
        Repository::Blob::MARKDOWN_EXTENSIONS.include?(File.extname(form[:path].to_s).downcase)
      end

      def highlight_url
        helpers.repository_file_edit_highlight_path(owner, repository.slug, ref: branch)
      end

      def default_summary
        Repositories::SaveFile.default_summary(path: form[:path].to_s, original_path: form[:original_path])
      end

      def summary
        form[:summary].presence || default_summary
      end

      def commit_to_new_branch?
        form[:commit_to] == "new_branch"
      end

      def new_branch_name
        form[:new_branch].presence || "patch-#{SecureRandom.hex(3)}"
      end

      def error_key
        form[:error]&.then { |status_| t("file_edits.errors.#{status_}") }
      end

      def conflict_lines
        form[:conflict_diff]&.files&.first&.lines
      end

      def line_classes(kind)
        case kind
        when :addition then "bg-lime-soft text-forest"
        when :deletion then "bg-danger-soft text-danger"
        when :hunk then "text-muted"
        else "text-ink"
        end
      end

      def indent_options
        [2, 4, 8]
      end
    end
  end
end
