import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = ["query", "item", "checkbox", "empty", "count"];
  static values = { total: Number, countTemplate: String };

  connect() {
    this.update();
  }

  filter() {
    const query = this.queryTarget.value.trim().toLocaleLowerCase();
    let visible = 0;
    this.itemTargets.forEach((item) => {
      const match = item.dataset.name.includes(query);
      item.hidden = !match;
      if (match) visible += 1;
    });
    this.emptyTarget.classList.toggle("hidden", visible > 0);
  }

  clear() {
    this.checkboxTargets.filter((checkbox) => checkbox.checked).forEach((checkbox) => {
      checkbox.checked = false;
      checkbox.dispatchEvent(new Event("change", { bubbles: true }));
    });
  }

  ignoreEnter(event) {
    event.preventDefault();
  }

  update() {
    const selected = this.checkboxTargets.filter((checkbox) => checkbox.checked).length;
    this.countTarget.textContent = this.countTemplateValue.replace("%{selected}", selected).replace("%{total}", this.totalValue);
  }
}
