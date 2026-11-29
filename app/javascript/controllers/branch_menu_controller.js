import { Controller } from "@hotwired/stimulus";

const INVALID_BRANCH = /[\s~^:?*[\\\x00-\x1f\x7f]|\.\.|\/\/|@\{|^[-/.]|[/.]$|\.lock(\/|$)/;

export default class extends Controller {
  static targets = ["tab", "input", "option", "group", "panel", "empty", "form", "nameField", "createOption", "createName", "createPanel"];
  static values = { tab: String, current: String };

  connect() {
    this.items = [];
    this.active = -1;
  }

  opened() {
    if (!this.element.open) return;

    this.inputTarget.value = "";
    this.filter();
    this.inputTarget.focus();
  }

  showTab({ params: { kind } }) {
    this.tabValue = kind;
    this.filter();
    this.inputTarget.focus();
  }

  tabValueChanged() {
    this.tabTargets.forEach((tab) => tab.setAttribute("aria-selected", tab.dataset.kind === this.tabValue));
    const placeholder = this.inputTarget.dataset[this.tabValue === "tag" ? "placeholderTag" : "placeholderBranch"];
    this.inputTarget.placeholder = placeholder;
    this.inputTarget.setAttribute("aria-label", placeholder);
  }

  filter() {
    const query = this.inputTarget.value.trim();
    const needle = query.toLowerCase();
    const visible = this.optionTargets.filter((option) => {
      const show = option.dataset.kind === this.tabValue && option.dataset.name.toLowerCase().includes(needle);
      option.hidden = !show;
      return show;
    });

    this.groupTargets.forEach((group) => {
      group.hidden = !visible.some((option) => option.dataset.group === group.dataset.group);
    });

    const exists = this.optionTargets.some((option) => option.dataset.name === query);
    const valid = query !== "" && !INVALID_BRANCH.test(query);
    const creatable = this.hasCreateOptionTarget && this.tabValue === "branch" && valid && !exists;
    if (this.hasCreateOptionTarget) {
      this.createOptionTarget.hidden = !creatable;
      this.createNameTargets.forEach((name) => (name.textContent = query));
      this.nameFieldTarget.value = creatable ? query : "";
    }

    this.items = creatable ? [...visible, this.createOptionTarget] : visible;
    this.showEmpty(query !== "" && !valid && this.tabValue === "branch" && !exists);

    const current = visible.findIndex((option) => option.dataset.name === this.currentValue);
    this.activate(needle === "" && current >= 0 ? current : 0);
  }

  showEmpty(invalid) {
    const empty = this.emptyTarget;
    empty.hidden = this.items.length > 0;
    empty.textContent = invalid ? empty.dataset.invalid : empty.dataset[this.tabValue === "tag" ? "emptyTag" : "emptyBranch"];
  }

  preview(event) {
    const index = this.items.indexOf(event.currentTarget);
    if (index >= 0) this.activate(index, { scroll: false });
  }

  navigate(event) {
    if (event.key === "ArrowDown" || event.key === "ArrowUp") {
      event.preventDefault();
      if (!this.items.length) return;
      const step = event.key === "ArrowDown" ? 1 : -1;
      this.activate((this.active + step + this.items.length) % this.items.length);
    } else if (event.key === "Enter") {
      event.preventDefault();
      const item = this.items[this.active];
      if (!item) return;
      this.hasCreateOptionTarget && item === this.createOptionTarget ? this.formTarget.requestSubmit() : item.click();
    }
  }

  activate(index, { scroll = true } = {}) {
    this.active = this.items.length ? index : -1;
    const item = this.items[this.active];
    this.items.forEach((option) => option.toggleAttribute("data-active", option === item));
    this.optionTargets.forEach((option) => option.hidden && option.removeAttribute("data-active"));
    if (this.hasCreateOptionTarget && item !== this.createOptionTarget) this.createOptionTarget.removeAttribute("data-active");
    if (item && scroll) item.scrollIntoView({ block: "nearest" });

    const creating = this.hasCreateOptionTarget && item === this.createOptionTarget;
    this.panelTargets.forEach((panel) => {
      panel.hidden = creating || !item || panel.dataset.name !== item.dataset.name || panel.dataset.kind !== item.dataset.kind;
    });
    if (this.hasCreatePanelTarget) this.createPanelTarget.hidden = !creating;
  }
}
