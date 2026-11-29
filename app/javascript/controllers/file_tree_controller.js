import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  async toggle(event) {
    const button = event.currentTarget;
    const row = button.closest("[data-node]");

    if (button.getAttribute("aria-expanded") === "true") {
      this.collapse(row);
      button.setAttribute("aria-expanded", "false");
    } else {
      button.disabled = true;
      try {
        await this.expand(row, button.dataset.url);
        button.setAttribute("aria-expanded", "true");
      } finally {
        button.disabled = false;
      }
    }
  }

  collapse(row) {
    const depth = Number(row.dataset.depth);
    let next = row.nextElementSibling;

    while (next && Number(next.dataset.depth) > depth) {
      const gone = next;
      next = next.nextElementSibling;
      gone.remove();
    }
  }

  async expand(row, url) {
    const response = await fetch(url, { headers: { Accept: "text/html" } });
    if (response.ok) row.insertAdjacentHTML("afterend", await response.text());
  }
}
