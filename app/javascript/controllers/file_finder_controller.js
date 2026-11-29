import { Controller } from "@hotwired/stimulus";

const LIMIT = 20;

export default class extends Controller {
  static targets = ["trigger", "dialog", "input", "results"];
  static values = { url: String, template: String, token: String, empty: String };

  connect() {
    this.paths = null;
    this.active = -1;
  }

  async open() {
    this.dialogTarget.showModal();
    this.inputTarget.focus();
    await this.load();
    this.filter();
  }

  async load() {
    if (this.paths) return;
    try {
      const response = await fetch(this.urlValue, { headers: { Accept: "application/json" } });
      this.paths = response.ok ? await response.json() : [];
    } catch {
      this.paths = [];
    }
  }

  filter() {
    if (!this.paths) return;
    const terms = this.inputTarget.value.toLowerCase().split(/\s+/).filter(Boolean);

    const matches = this.paths
      .filter((path) => terms.every((term) => path.toLowerCase().includes(term)))
      .sort((a, b) => this.score(a, terms) - this.score(b, terms) || a.length - b.length)
      .slice(0, LIMIT);
    this.render(matches);
  }

  score(path, terms) {
    const name = path.slice(path.lastIndexOf("/") + 1).toLowerCase();
    return terms.every((term) => name.includes(term)) ? 0 : 1;
  }

  render(matches) {
    this.resultsTarget.replaceChildren(...(matches.length ? matches.map((path) => this.item(path)) : [this.emptyItem()]));
    this.active = matches.length ? 0 : -1;
    this.highlight();
  }

  item(path) {
    const li = document.createElement("li");
    const link = document.createElement("a");
    link.href = this.templateValue.replace(this.tokenValue, path.split("/").map(encodeURIComponent).join("/"));
    link.textContent = path;
    link.setAttribute("role", "option");
    link.className = "block truncate rounded-full px-3 py-2 font-mono text-[13px] hover:bg-field";
    li.append(link);
    return li;
  }

  emptyItem() {
    const li = document.createElement("li");
    li.textContent = this.emptyValue;
    li.className = "px-2.5 py-2 text-sm text-muted";
    return li;
  }

  navigate(event) {
    const links = this.links();
    if (!links.length) return;

    if (event.key === "ArrowDown" || event.key === "ArrowUp") {
      event.preventDefault();
      const step = event.key === "ArrowDown" ? 1 : -1;
      this.active = (this.active + step + links.length) % links.length;
      this.highlight();
    } else if (event.key === "Enter" && this.active >= 0) {
      event.preventDefault();
      links[this.active].click();
    }
  }

  highlight() {
    this.links().forEach((link, index) => {
      const selected = index === this.active;
      link.classList.toggle("bg-field", selected);
      link.setAttribute("aria-selected", selected);
      if (selected) link.scrollIntoView({ block: "nearest" });
    });
  }

  links() {
    return Array.from(this.resultsTarget.querySelectorAll("a"));
  }

  shortcut(event) {
    if (event.key !== "t" || event.metaKey || event.ctrlKey || event.altKey) return;
    const target = event.target;
    if (target.isContentEditable || ["INPUT", "TEXTAREA", "SELECT"].includes(target.tagName)) return;

    event.preventDefault();
    this.open();
  }

  backdrop(event) {
    if (event.target === this.dialogTarget) this.dialogTarget.close();
  }

  reset() {
    this.inputTarget.value = "";
    this.resultsTarget.replaceChildren();
    this.active = -1;
  }

  disconnect() {
    if (this.dialogTarget.open) this.dialogTarget.close();
  }
}
