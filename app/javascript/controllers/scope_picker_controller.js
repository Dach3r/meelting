import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = ["tab", "panel", "count", "toggle"];
  static values = { allLabel: String, noneLabel: String };

  connect() {
    this.show(this.tabTargets[0].dataset.group);
    this.refresh();
  }

  select(event) {
    this.show(event.currentTarget.dataset.group);
  }

  navigate(event) {
    const step = { ArrowDown: 1, ArrowRight: 1, ArrowUp: -1, ArrowLeft: -1 }[event.key];
    if (!step) return;

    event.preventDefault();
    const index = this.tabTargets.indexOf(document.activeElement);
    const tab = this.tabTargets[(index + step + this.tabTargets.length) % this.tabTargets.length];
    this.show(tab.dataset.group);
    tab.focus();
  }

  toggleAll(event) {
    const boxes = this.boxes(event.currentTarget.dataset.group);
    const all = boxes.every((box) => box.checked);
    boxes.forEach((box) => (box.checked = !all));
    this.refresh();
  }

  refresh() {
    this.countTargets.forEach((count) => {
      const boxes = this.boxes(count.dataset.group);
      const selected = boxes.filter((box) => box.checked).length;
      count.textContent = `${selected}/${boxes.length}`;
      count.dataset.active = selected > 0;
    });
    this.toggleTargets.forEach((toggle) => {
      const boxes = this.boxes(toggle.dataset.group);
      toggle.textContent = boxes.every((box) => box.checked) ? this.noneLabelValue : this.allLabelValue;
    });
  }

  show(group) {
    this.tabTargets.forEach((tab) => {
      const active = tab.dataset.group === group;
      tab.setAttribute("aria-selected", active);
      tab.tabIndex = active ? 0 : -1;
    });
    this.panelTargets.forEach((panel) => (panel.hidden = panel.dataset.group !== group));
  }

  boxes(group) {
    const panel = this.panelTargets.find((target) => target.dataset.group === group);
    return [...panel.querySelectorAll("input[type=checkbox]")];
  }
}
