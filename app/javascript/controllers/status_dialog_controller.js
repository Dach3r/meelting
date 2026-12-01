import { Controller } from "@hotwired/stimulus";

const dismissDelay = 3000;

export default class extends Controller {
  static targets = ["progress"];

  connect() {
    this.element.showModal();

    if (!window.matchMedia("(prefers-reduced-motion: reduce)").matches) {
      this.progressAnimation = this.progressTarget.animate(
        [{ transform: "scaleX(1)" }, { transform: "scaleX(0)" }],
        { duration: dismissDelay, fill: "forwards" }
      );
    }

    this.dismissTimeout = window.setTimeout(() => this.element.close(), dismissDelay);
  }

  disconnect() {
    window.clearTimeout(this.dismissTimeout);
    this.progressAnimation?.cancel();
  }

  dismiss() {
    this.element.remove();
  }
}
