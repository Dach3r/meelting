import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = ["dialog", "form"];

  open() {
    this.dialogTarget.showModal();
  }

  cancel() {
    this.dialogTarget.close();
  }

  reset() {
    if (this.dialogTarget.open) this.dialogTarget.close();
    this.clear();
  }

  clear() {
    this.formTarget.reset();
  }
}
