import { Controller } from "@hotwired/stimulus";

// Textarea with a line-number gutter, indentation and Enter/Tab helpers.
// The server-highlighted source sits behind the transparent textarea.
export default class extends Controller {
  static targets = [
    "textarea",
    "highlight",
    "gutter",
    "directory",
    "name",
    "editPane",
    "previewPane",
    "indentStyle",
    "indentWidth",
    "commitDialog",
    "newBranch",
    "newBranchField",
  ];
  static values = { previewUrl: String, highlightUrl: String, content: String };

  connect() {
    this.textareaTarget.value = this.contentValue;
    this.updateGutter();
    this.showPlainText();
    this.renderHighlight();
  }

  disconnect() {
    clearTimeout(this.highlightTimer);
  }

  update() {
    this.updateGutter();
    this.scheduleHighlight();
  }

  updateGutter() {
    const lines = this.textareaTarget.value.split("\n");
    const longest = Math.max(...lines.map((line) => line.length));
    const minWidth = `calc(${longest + 2}ch + 1rem)`;
    this.gutterTarget.textContent = lines.map((_, index) => index + 1).join("\n");
    this.textareaTarget.style.minWidth = minWidth;
    this.highlightTarget.style.minWidth = minWidth;
  }

  scheduleHighlight() {
    this.showPlainText();
    clearTimeout(this.highlightTimer);
    this.highlightTimer = setTimeout(() => this.renderHighlight(), 150);
  }

  // Until the server answers, the typed text is the only visible copy, so it must not be transparent.
  showPlainText() {
    this.highlightTarget.hidden = true;
    this.textareaTarget.classList.replace("text-transparent", "text-ink");
  }

  showHighlight() {
    this.highlightTarget.hidden = false;
    this.textareaTarget.classList.replace("text-ink", "text-transparent");
  }

  async renderHighlight() {
    const request = (this.highlightRequest = (this.highlightRequest ?? 0) + 1);
    const body = new FormData();
    body.append("content", this.textareaTarget.value);
    body.append("path", this.directoryTarget.value + this.nameTarget.value);

    const response = await fetch(this.highlightUrlValue, {
      method: "POST",
      body,
      headers: { Accept: "text/html", "X-CSRF-Token": document.querySelector("meta[name='csrf-token']")?.content ?? "" },
    });
    if (request !== this.highlightRequest || !response.ok) return;

    this.highlightTarget.innerHTML = await response.text();
    this.showHighlight();
  }

  keydown(event) {
    if (event.key === "Tab" && !event.ctrlKey && !event.metaKey && !event.altKey) {
      event.preventDefault();
      if (event.shiftKey) {
        this.outdentLine();
      } else {
        this.insertAtCursor(this.indentUnit);
      }
      return;
    }

    if (event.key === "Enter" && !event.shiftKey && !event.isComposing) {
      event.preventDefault();
      const indent = this.currentLineIndent();
      this.insertAtCursor(`\n${indent}`);
    }
  }

  get indentUnit() {
    if (this.indentStyleTarget.value === "tabs") return "\t";

    return " ".repeat(Number(this.indentWidthTarget.value));
  }

  insertAtCursor(text) {
    const textarea = this.textareaTarget;
    const start = textarea.selectionStart;
    const end = textarea.selectionEnd;
    textarea.setRangeText(text, start, end, "end");
    this.update();
  }

  currentLineStart() {
    const textarea = this.textareaTarget;
    return textarea.value.lastIndexOf("\n", textarea.selectionStart - 1) + 1;
  }

  currentLineIndent() {
    const textarea = this.textareaTarget;
    const lineStart = this.currentLineStart();
    return textarea.value.slice(lineStart).match(/^[ \t]*/)[0].slice(0, textarea.selectionStart - lineStart);
  }

  outdentLine() {
    const textarea = this.textareaTarget;
    const lineStart = this.currentLineStart();
    const removable = textarea.value.slice(lineStart).match(/^(\t| {1,8})/);
    if (!removable) return;

    const amount = removable[0] === "\t" ? 1 : Math.min(removable[0].length, this.indentUnit.length);
    textarea.setRangeText("", lineStart, lineStart + amount, "preserve");
    this.update();
  }

  showEdit() {
    this.setMode("edit");
  }

  showPreview() {
    this.setMode("preview");
    this.renderPreview();
  }

  async renderPreview() {
    const body = new FormData();
    body.append("content", this.textareaTarget.value);
    body.append("path", this.directoryTarget.value + this.nameTarget.value);

    const response = await fetch(this.previewUrlValue, {
      method: "POST",
      body,
      headers: { Accept: "text/html", "X-CSRF-Token": document.querySelector("meta[name='csrf-token']")?.content ?? "" },
    });
    this.previewPaneTarget.innerHTML = response.ok ? await response.text() : "";
  }

  setMode(mode) {
    const preview = mode === "preview";
    this.editPaneTarget.hidden = preview;
    this.previewPaneTarget.hidden = !preview;
    this.element.querySelector("#file_edit_show_edit")?.setAttribute("aria-pressed", String(!preview));
    this.element.querySelector("#file_edit_show_preview")?.setAttribute("aria-pressed", String(preview));
  }

  openCommit() {
    if (!this.nameTarget.reportValidity()) return;

    this.commitDialogTarget.showModal();
  }

  closeCommit() {
    this.commitDialogTarget.close();
  }

  toggleNewBranch(event) {
    const newBranch = event.target.value === "new_branch";
    this.newBranchTarget.disabled = !newBranch;
    this.newBranchFieldTarget.hidden = !newBranch;
  }
}
