import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = ["dismissButton"];

  connect() {
    this.dismissButtonTarget.hidden = false;
    this.dismissTimeout = window.setTimeout(() => this.dismiss(), 3000);
  }

  disconnect() {
    window.clearTimeout(this.dismissTimeout);
  }

  dismiss() {
    this.element.remove();
  }
}
