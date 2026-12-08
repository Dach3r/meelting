import { Controller } from "@hotwired/stimulus";

const INLINE_TOOLS = {
  bold: { before: "**", after: "**" },
  italic: { before: "_", after: "_" },
  code: { before: "`", after: "`" },
  link: { before: "[", after: "]()" }
};

const LINE_TOOLS = {
  quote: "> ",
  list: "- "
};

export default class extends Controller {
  static targets = ["textarea", "writeTab", "previewTab", "writePane", "previewPane"];
  static values = { previewUrl: String, empty: String };

  showWrite() {
    this.setMode("write");
  }

  showPreview() {
    this.setMode("preview");
    this.renderPreview();
  }

  async renderPreview() {
    const body = new FormData();
    body.append("body", this.textareaTarget.value);

    const response = await fetch(this.previewUrlValue, {
      method: "POST",
      body,
      headers: { Accept: "text/html", "X-CSRF-Token": document.querySelector("meta[name='csrf-token']")?.content ?? "" }
    });
    const html = response.ok ? await response.text() : "";
    if (html.trim()) {
      this.previewPaneTarget.innerHTML = html;
    } else {
      const empty = document.createElement("p");
      empty.textContent = this.emptyValue;
      this.previewPaneTarget.replaceChildren(empty);
    }
  }

  setMode(mode) {
    const preview = mode === "preview";
    this.writePaneTarget.hidden = preview;
    this.previewPaneTarget.hidden = !preview;
    this.writeTabTarget.setAttribute("aria-pressed", String(!preview));
    this.previewTabTarget.setAttribute("aria-pressed", String(preview));
  }

  format(event) {
    const name = event.params.format;
    const textarea = this.textareaTarget;
    const { value, selectionStart: start, selectionEnd: end } = textarea;

    if (name in LINE_TOOLS) {
      const lineStart = start === 0 ? 0 : value.lastIndexOf("\n", start - 1) + 1;
      const prefix = LINE_TOOLS[name];
      const block = value.slice(lineStart, end).split("\n").map((line) => prefix + line).join("\n");
      textarea.setRangeText(block, lineStart, end, "select");
    } else if (name in INLINE_TOOLS) {
      const { before, after } = INLINE_TOOLS[name];
      const selected = value.slice(start, end);
      textarea.setRangeText(before + selected + after, start, end, "end");
      if (selected) textarea.setSelectionRange(start + before.length, start + before.length + selected.length);
      else textarea.setSelectionRange(start + before.length, start + before.length);
    }

    textarea.focus();
  }

  keydown(event) {
    if (event.key === "Enter" && (event.metaKey || event.ctrlKey)) {
      event.preventDefault();
      this.element.closest("form")?.requestSubmit();
    }
  }
}
