import { Controller } from "@hotwired/stimulus";

// Plain textarea with a line-number gutter, indentation and an opt-in Tab that moves focus.
export default class extends Controller {
  static targets = [
    "textarea",
    "gutter",
    "path",
    "editPane",
    "previewPane",
    "indentStyle",
    "indentWidth",
    "commitDialog",
    "newBranch",
    "newBranchField",
  ];
  static values = { previewUrl: String, content: String };

  connect() {
    this.tabMovesFocus = false;
    this.textareaTarget.value = this.contentValue;
    this.updateGutter();
  }

  update() {
    this.updateGutter();
  }

  // The line numbers do not scroll on their own, so wheel over them scrolls the text.
  forwardWheel(event) {
    event.preventDefault();
    this.textareaTarget.scrollTop += event.deltaY;
    this.textareaTarget.scrollLeft += event.deltaX;
  }

  syncScroll() {
    this.gutterTarget.scrollTop = this.textareaTarget.scrollTop;
  }

  updateGutter() {
    const lines = this.textareaTarget.value.split("\n").length;
    this.gutterTarget.textContent = Array.from({ length: lines }, (_, index) => index + 1).join("\n");
    this.syncScroll();
  }

  keydown(event) {
    if (event.ctrlKey && event.shiftKey && event.key.toLowerCase() === "m") {
      event.preventDefault();
      this.tabMovesFocus = !this.tabMovesFocus;
      return;
    }

    if (event.key === "Tab" && !this.tabMovesFocus && !event.ctrlKey && !event.metaKey && !event.altKey) {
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
    body.append("path", this.pathTarget.value);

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
    if (!this.pathTarget.reportValidity()) return;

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
