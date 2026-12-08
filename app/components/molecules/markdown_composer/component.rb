module Molecules
  module MarkdownComposer
    class Component < ViewComponent::Base
      TOOLS = {
        bold: { icon: :bold, before: "**", after: "**" },
        italic: { icon: :italic, before: "_", after: "_" },
        code: { icon: :code, before: "`", after: "`" },
        link: { icon: :link, before: "[", after: "]()" },
        quote: { icon: :quote, prefix: "> " },
        list: { icon: :list, prefix: "- " }
      }.freeze

      def initialize(form:, attribute:, preview_url:, label:, submit_label:, placeholder: nil, rows: 4, toolbar: true, maxlength: nil, **html_options)
        @form = form
        @attribute = attribute
        @preview_url = preview_url
        @label = label
        @submit_label = submit_label
        @placeholder = placeholder
        @rows = rows
        @toolbar = toolbar
        @maxlength = maxlength
        @html_options = html_options
      end

      def call
        tag.div class: class_names("flex min-w-0 flex-col overflow-hidden rounded-[14px] border border-line bg-field transition-colors focus-within:bg-chip/50", @html_options[:class]),
          data: { controller: "markdown-composer", markdown_composer_preview_url_value: @preview_url, markdown_composer_empty_value: t("markdown_composer.nothing_to_preview"), **@html_options.fetch(:data, {}) },
          id: @html_options[:id] do
          safe_join([header, editor, footer])
        end
      end

      private

      attr_reader :form, :attribute, :rows, :maxlength

      def header
        tag.div class: "flex flex-wrap items-center gap-2 border-b border-line bg-raised px-3 py-2 text-[13px]" do
          safe_join([mode_tabs, (toolbar if @toolbar)].compact)
        end
      end

      def mode_tabs
        tag.div role: "group", aria: { label: t("markdown_composer.modes") }, class: "flex rounded-lg border border-line bg-field p-0.5" do
          safe_join([
            tag.button(t("markdown_composer.write"), type: "button", aria: { pressed: "true" }, data: { markdown_composer_target: "writeTab", action: "markdown-composer#showWrite" },
              class: "cursor-pointer rounded-md px-2.5 py-1 font-semibold text-muted aria-pressed:bg-surface aria-pressed:text-ink focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-ring"),
            tag.button(t("markdown_composer.preview"), type: "button", aria: { pressed: "false" }, data: { markdown_composer_target: "previewTab", action: "markdown-composer#showPreview" },
              class: "cursor-pointer rounded-md px-2.5 py-1 font-semibold text-muted aria-pressed:bg-surface aria-pressed:text-ink focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-ring")
          ])
        end
      end

      def toolbar
        tag.div role: "toolbar", aria: { label: t("markdown_composer.toolbar") }, class: "ml-auto flex items-center gap-0.5" do
          safe_join(TOOLS.map do |name, tool|
            tag.button type: "button", title: t("markdown_composer.tools.#{name}"), aria: { label: t("markdown_composer.tools.#{name}") },
              data: { markdown_composer_format_param: name, action: "markdown-composer#format" },
              class: "inline-grid size-7 cursor-pointer place-items-center rounded-md text-muted hover:bg-chip hover:text-ink focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-ring" do
              render Atoms::Icon::Component.new(name: tool[:icon], class: "size-4", "aria-hidden": true)
            end
          end)
        end
      end

      def editor
        tag.div class: "relative min-h-0", style: "min-height: calc(#{rows} * 1.5rem + 1.5rem)" do
          safe_join([
            tag.div(data: { markdown_composer_target: "writePane" }) do
              form.text_area(attribute, rows: rows, maxlength: maxlength, required: true, placeholder: @placeholder, "aria-label": @label,
                class: "block w-full resize-none bg-transparent px-4 py-3 focus:shadow-none! text-[15px] leading-6 text-ink outline-none placeholder:text-faint",
                data: { markdown_composer_target: "textarea", action: "keydown->markdown-composer#keydown" })
            end,
            tag.div(hidden: true, data: { markdown_composer_target: "previewPane" }, class: "markdown-body min-h-full px-4 py-3 text-[15px]")
          ])
        end
      end

      def footer
        tag.div class: "flex items-center justify-between gap-3 border-t border-line px-3 py-2" do
          safe_join([
            tag.span(t("markdown_composer.markdown_supported"), class: "text-[13px] text-faint"),
            form.submit(@submit_label, class: "inline-flex h-9 cursor-pointer items-center whitespace-nowrap rounded-full border border-lime bg-lime px-4 text-sm font-bold text-on-lime hover:brightness-95")
          ])
        end
      end
    end
  end
end
