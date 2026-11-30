import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = ["select", "panel"];

  connect() {
    if (this.hasSelectTarget) this.select();
  }

  select() {
    this.panelTargets.forEach((panel) => {
      panel.hidden = panel.dataset.transport !== this.selectTarget.value;
    });
  }
}
