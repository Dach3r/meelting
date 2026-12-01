import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = ["header"];

  headerTargetConnected(header) {
    const updateHeight = () => {
      const height = header.getBoundingClientRect().height;
      this.element.style.setProperty("--repository-header-height", `${height}px`);
    };

    updateHeight();
    this.headerObserver = new ResizeObserver(updateHeight);
    this.headerObserver.observe(header, { box: "border-box" });
  }

  headerTargetDisconnected() {
    this.headerObserver.disconnect();
    this.element.style.removeProperty("--repository-header-height");
  }
}
