import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = ["input", "selected", "inputs", "options", "option", "empty", "arrow"];
  static values = { removeLabelTemplate: String, empty: String, selectedEmpty: String };

  connect() {
    this.activeIndex = -1;
    this.syncPlaceholder();
  }

  focusInput() {
    this.inputTarget.focus();
  }

  open() {
    this.optionsTarget.classList.remove("hidden");
    this.optionsTarget.classList.add("flex");
    this.inputTarget.setAttribute("aria-expanded", "true");
    this.arrowTarget.classList.add("rotate-180");
    this.filter();
  }

  close() {
    this.optionsTarget.classList.add("hidden");
    this.optionsTarget.classList.remove("flex");
    this.inputTarget.setAttribute("aria-expanded", "false");
    this.arrowTarget.classList.remove("rotate-180");
    this.inputTarget.removeAttribute("aria-activedescendant");
    this.optionTargets.forEach((option) => option.removeAttribute("data-active"));
    this.activeIndex = -1;
  }

  outside(event) {
    if (!this.element.contains(event.target)) this.close();
  }

  selectedRepositoryIds() {
    return new Set(Array.from(this.element.closest("form").querySelectorAll('input[name="task[repository_ids][]"]:checked'), (input) => input.value));
  }

  repositoriesChanged(event) {
    if (event.target.name !== "task[repository_ids][]" || event.target.form !== this.element.closest("form")) return;

    const repositoryIds = this.selectedRepositoryIds();
    this.optionTargets.forEach((option) => {
      if (option.dataset.selected !== "true" || repositoryIds.has(option.dataset.repositoryId)) return;

      this.selectedTarget.querySelector(`[data-label-chip="${option.dataset.labelId}"] button`)?.click();
    });
  }

  filter() {
    this.openIfClosed();
    const query = this.inputTarget.value.trim().toLocaleLowerCase();
    const repositoryIds = this.selectedRepositoryIds();
    const options = this.optionTargets.filter((option) => repositoryIds.has(option.dataset.repositoryId));
    this.visibleOptions = this.optionTargets.filter((option) => {
      const visible = repositoryIds.has(option.dataset.repositoryId) && option.dataset.selected !== "true" && option.dataset.labelName.toLocaleLowerCase().includes(query);
      option.hidden = !visible;
      return visible;
    });
    const allSelected = query.length === 0 && options.length > 0 && options.every((option) => option.dataset.selected === "true");
    this.emptyTarget.textContent = allSelected ? this.selectedEmptyValue : this.emptyValue;
    this.emptyTarget.classList.toggle("hidden", this.visibleOptions.length > 0);
    this.activate(this.visibleOptions.length ? 0 : -1);
  }

  add(event) {
    const option = event.currentTarget;
    const { labelId: id, labelName: name } = option.dataset;
    if (option.dataset.selected === "true") return;

    const input = document.createElement("input");
    input.type = "hidden";
    input.name = "task[label_ids][]";
    input.value = id;
    input.dataset.labelPickerId = id;
    this.inputsTarget.append(input);

    const chip = document.createElement("span");
    chip.dataset.labelChip = id;
    chip.className = "inline-flex flex-none items-center gap-1.5 rounded-full border border-line bg-selected px-2.5 py-1 text-sm text-on-selected";
    const text = document.createElement("span");
    text.textContent = name;
    chip.append(text);

    const remove = document.createElement("button");
    remove.type = "button";
    remove.dataset.labelId = id;
    remove.dataset.action = "label-picker#remove";
    remove.className = "cursor-pointer font-semibold";
    remove.setAttribute("aria-label", this.removeLabelTemplateValue.replace("%{label}", name));
    remove.textContent = "×";
    chip.append(remove);
    this.selectedTarget.append(chip);
    this.selectedTarget.scrollLeft = this.selectedTarget.scrollWidth;
    this.syncPlaceholder();

    option.dataset.selected = "true";
    this.element.dispatchEvent(new CustomEvent("task-draft:change", { bubbles: true }));
    this.inputTarget.value = "";
    this.filter();
    this.inputTarget.focus();
  }

  remove(event) {
    const id = event.currentTarget.dataset.labelId;
    this.inputsTarget.querySelectorAll("[data-label-picker-id]").forEach((input) => {
      if (input.dataset.labelPickerId === id) input.remove();
    });
    const option = this.optionTargets.find((item) => item.dataset.labelId === id);
    if (option) option.dataset.selected = "false";
    event.currentTarget.closest("[data-label-chip]").remove();
    this.element.dispatchEvent(new CustomEvent("task-draft:change", { bubbles: true }));
    this.syncPlaceholder();
    if (!this.optionsTarget.classList.contains("hidden")) this.filter();
  }

  syncPlaceholder() {
    this.inputTarget.placeholder = this.selectedTarget.querySelector("[data-label-chip]")
      ? ""
      : this.inputTarget.dataset.emptyPlaceholder;
  }

  preventBlur(event) {
    event.preventDefault();
  }

  navigate(event) {
    if (event.key === "ArrowDown" || event.key === "ArrowUp") {
      event.preventDefault();
      this.open();
      if (!this.visibleOptions.length) return;
      const step = event.key === "ArrowDown" ? 1 : -1;
      const start = this.activeIndex < 0 ? (step > 0 ? -1 : 0) : this.activeIndex;
      this.activate((start + step + this.visibleOptions.length) % this.visibleOptions.length);
    } else if (event.key === "Enter" && !this.optionsTarget.classList.contains("hidden")) {
      event.preventDefault();
      this.visibleOptions[this.activeIndex]?.click();
    } else if (event.key === "Escape") {
      this.close();
    }
  }

  activate(index) {
    this.activeIndex = index;
    this.visibleOptions?.forEach((option, i) => {
      option.toggleAttribute("data-active", i === index);
      option.setAttribute("aria-selected", i === index ? "true" : "false");
      if (i === index) this.inputTarget.setAttribute("aria-activedescendant", `label-option-${option.dataset.labelId}`);
    });
    if (index < 0) this.inputTarget.removeAttribute("aria-activedescendant");
  }

  openIfClosed() {
    if (this.optionsTarget.classList.contains("hidden")) this.open();
  }
}
