module MarkdownHelper
  TAGS = %w[a blockquote br code del em h1 h2 h3 h4 h5 h6 hr li ol p pre strong table tbody td th thead tr ul].freeze
  ATTRIBUTES = %w[href title align].freeze

  def render_markdown(text)
    return "" if text.blank?

    html = Commonmarker.to_html(text, options: { extension: { autolink: true, strikethrough: true, table: true }, render: { unsafe: false } })
    sanitize(html, tags: TAGS, attributes: ATTRIBUTES)
  end
end
