import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = ["select", "tab", "panel"];

  connect() {
    if (this.hasSelectTarget) this.select();
  }

  select(event) {
    const transport = this.hasSelectTarget
      ? this.selectTarget.value
      : event.currentTarget.dataset.transport;

    this.tabTargets.forEach((tab) => {
      tab.setAttribute("aria-pressed", tab.dataset.transport === transport);
    });
    this.panelTargets.forEach((panel) => {
      panel.hidden = panel.dataset.transport !== transport;
    });
  }
}
