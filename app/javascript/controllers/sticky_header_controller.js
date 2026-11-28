import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = ["header"];

  connect() {
    this.observer = new ResizeObserver(() => {
      this.element.style.setProperty("--sticky-header-height", `${this.headerTarget.offsetHeight}px`);
    });
    this.observer.observe(this.headerTarget);
  }

  disconnect() {
    this.observer.disconnect();
  }
}
