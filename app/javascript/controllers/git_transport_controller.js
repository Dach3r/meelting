import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = ["select", "tab", "panel"];

  connect() {
    const requestedTransport = new URLSearchParams(window.location.search).get("transport");
    const availableTransports = this.hasSelectTarget
      ? Array.from(this.selectTarget.options, (option) => option.value)
      : this.tabTargets.map((tab) => tab.dataset.transport);
    const transport = availableTransports.includes(requestedTransport)
      ? requestedTransport
      : (this.hasSelectTarget ? this.selectTarget.value : availableTransports[0]);

    if (this.hasSelectTarget) this.selectTarget.value = transport;
    this.updateTransport(transport);
  }

  select(event) {
    const transport = this.hasSelectTarget
      ? this.selectTarget.value
      : event.currentTarget.dataset.transport;

    this.updateTransport(transport);
  }

  updateTransport(transport) {
    this.tabTargets.forEach((tab) => {
      tab.setAttribute("aria-pressed", tab.dataset.transport === transport);
    });
    this.panelTargets.forEach((panel) => {
      panel.hidden = panel.dataset.transport !== transport;
    });
  }
}
