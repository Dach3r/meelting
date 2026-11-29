import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = ["source", "label", "idleIcon", "doneIcon"];
  static values = { copied: String };

  async copy() {
    try {
      await navigator.clipboard.writeText(this.sourceTarget.textContent.trim());
    } catch {
      return;
    }
    const original = this.labelTarget.textContent;
    this.labelTarget.textContent = this.copiedValue;
    this.#showDone(true);
    setTimeout(() => {
      this.labelTarget.textContent = original;
      this.#showDone(false);
    }, 2000);
  }

  #showDone(done) {
    if (this.hasIdleIconTarget)
      this.idleIconTarget.classList.toggle("hidden", done);
    if (this.hasDoneIconTarget)
      this.doneIconTarget.classList.toggle("hidden", !done);
  }
}
