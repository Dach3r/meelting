module Repositories
  # GitHub-flavored Markdown from a repository file: raw HTML goes through a safe list, relative
  # links and images point at the repository, and fenced code is highlighted with Rouge.
  class RenderMarkdown
    include Rails.application.routes.url_helpers
    include RepositoriesHelper

    OPTIONS = {
      extension: { table: true, strikethrough: true, autolink: true, tasklist: true, footnotes: true, header_ids: "" },
      render: { unsafe: true }
    }.freeze
    TAGS = %w[
      a abbr b blockquote br code dd del details div dl dt em h1 h2 h3 h4 h5 h6 hr i img input ins kbd li mark
      ol p picture pre s section source span strong sub summary sup table tbody td tfoot th thead tr ul
    ].freeze
    ATTRIBUTES = %w[align alt checked colspan disabled height href id lang media open rowspan src srcset start title type width].freeze
    ID_PREFIX = "user-content-".freeze
    SCHEME = /\A[a-z][a-z0-9+.-]*:/i

    def self.call(text, repository:, ref:, path:, anchor_namespace: nil)
      new(text, repository:, ref:, path:, anchor_namespace:).call
    end

    def initialize(text, repository:, ref:, path:, anchor_namespace: nil)
      @text = text
      @repository = repository
      @ref = ref
      @path = path
      @anchor_namespace = anchor_namespace
    end

    def call
      Rails.cache.fetch(["markdown", repository.id, ref, path, anchor_namespace, Digest::SHA256.hexdigest(text)]) do
        html = Commonmarker.to_html(text, options: OPTIONS, plugins: { syntax_highlighter: nil })
        fragment = Nokogiri::HTML5.fragment(sanitizer.sanitize(html, tags: TAGS, attributes: ATTRIBUTES))
        fragment.css("input").each { |input_| input_["type"] == "checkbox" ? input_["disabled"] = "" : input_.remove }
        fragment.css("a[href]").each { |link_| link_["href"] = link_target(link_["href"]) }
        prefix_ids(fragment)
        fragment.css("img[src], source[src]").each { |image_| image_["src"] = image_target(image_["src"]) }
        fragment.css("pre[lang]").each { |pre_| highlight(pre_) }
        fragment.to_html
      end.html_safe # rubocop:disable Rails/OutputSafety
    end

    private

    attr_reader :text, :repository, :ref, :path, :anchor_namespace

    def sanitizer
      Rails::HTML::Sanitizer.best_supported_vendor.safe_list_sanitizer.new
    end

    def link_target(url)
      target, fragment = resolve(url)
      return url unless target

      location = target.end_with?("/") ? repository_code_path(repository, ref: ref, path: target.delete_suffix("/")) : repository_file_path(repository, target, ref: ref)
      fragment ? "#{location}##{prefixed(fragment)}" : location
    end

    def image_target(url)
      target, = resolve(url)
      return url unless target

      repository_raw_file_path(repository, target, ref: ref)
    end

    # A relative URL resolved against the file's folder, or nil for absolute URLs and anchors.
    def resolve(url)
      return if url.blank? || url.start_with?("#", "/") || url.match?(SCHEME)

      target, fragment = url.split("#", 2)
      target = target.split("?", 2).first.to_s
      clean = Pathname(File.dirname(path)).join(target).cleanpath.to_s
      return if clean.start_with?("..") || clean == "."

      [target.end_with?("/") ? "#{clean}/" : clean, fragment]
    end

    # Ids from the document are namespaced so they cannot collide with the page's own, and
    # in-page links follow them. Heading anchors and footnotes get classes back for styling.
    def prefix_ids(fragment)
      fragment.css("[id]").each { |node_| node_["id"] = local_anchor_id(node_["id"]) }
      fragment.css("a[href^='#']").each { |link_| link_["href"] = "##{local_anchor_id(link_["href"].delete_prefix("#"))}" if link_["href"].length > 1 }
      fragment.css("h1, h2, h3, h4, h5, h6").each do |heading_|
        anchor = heading_.element_children.last
        anchor["class"] = "heading-anchor" if anchor&.name == "a" && anchor.content.empty? && anchor["href"] == "##{heading_["id"]}"
      end
      fragment.css("section").each { |section_| section_["class"] = "footnotes" if section_.at_css("> ol > li[id^='#{local_anchor_id("fn-")}']") }
    end

    def local_anchor_id(id)
      return prefixed(id) unless anchor_namespace

      "#{ID_PREFIX}#{anchor_namespace}-#{id.delete_prefix(ID_PREFIX)}"
    end

    def prefixed(id)
      id.start_with?(ID_PREFIX) ? id : "#{ID_PREFIX}#{id}"
    end

    def highlight(pre)
      lexer = Rouge::Lexer.find_fancy(pre["lang"]) or return
      code = pre.at_css("code") or return
      code.inner_html = Rouge::Formatters::HTML.new.format(lexer.lex(code.text))
      pre["class"] = "highlight"
    rescue StandardError
      nil
    end
  end
end
