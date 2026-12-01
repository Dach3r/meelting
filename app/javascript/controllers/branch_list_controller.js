import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = ["input", "item", "panel", "empty"];
  static values = { selected: String };

  connect() {
    this.select(this.selectedValue || this.itemTargets[0]?.dataset.name);
  }

  choose(event) {
    this.select(event.currentTarget.dataset.name);
  }

  select(name) {
    this.selectedValue = name;
    this.itemTargets.forEach((item) =>
      item.setAttribute("aria-selected", item.dataset.name === name),
    );
    this.panelTargets.forEach(
      (panel) => (panel.hidden = panel.dataset.name !== name),
    );
  }

  filter() {
    const needle = this.inputTarget.value.trim().toLowerCase();
    const visible = this.itemTargets.filter((item) => {
      const show = item.dataset.name.toLowerCase().includes(needle);
      item.hidden = !show;
      return show;
    });
    this.emptyTarget.hidden = visible.length > 0;
    if (visible.length && !visible.some((item) => item.dataset.name === this.selectedValue)) {
      this.select(visible[0].dataset.name);
    }
  }
}
