import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = ["tab", "panel"];

  connect() {
    const requestedTransport = new URLSearchParams(window.location.search).get("transport");
    const availableTransports = this.panelTargets.map((panel) => panel.dataset.transport);
    const transport = availableTransports.includes(requestedTransport)
      ? requestedTransport
      : availableTransports[0];

    this.updateTransport(transport);
  }

  select(event) {
    this.updateTransport(event.currentTarget.dataset.transport);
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
