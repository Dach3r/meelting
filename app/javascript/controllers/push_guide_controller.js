import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = ["tab", "panel"];

  select(event) {
    const mode = event.currentTarget.dataset.mode;
    this.tabTargets.forEach((tab) => {
      tab.setAttribute("aria-pressed", String(tab.dataset.mode === mode));
    });
    this.panelTargets.forEach((panel) => {
      panel.hidden = panel.dataset.mode !== mode;
    });
  }
}
