import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = ["item", "empty"];

  filter(event) {
    const query = event.target.value.trim().toLowerCase();
    let matches = 0;

    for (const item of this.itemTargets) {
      item.hidden = !item.textContent.toLowerCase().includes(query);
      if (!item.hidden) matches++;
    }

    this.emptyTarget.hidden = matches > 0;
  }

  reveal(event) {
    const file = document.getElementById(event.currentTarget.hash.slice(1));
    if (file) file.open = true;
  }
}
