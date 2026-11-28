import { Controller } from "@hotwired/stimulus";

const LIMIT = 20;

export default class extends Controller {
  static targets = ["input", "results"];
  static values = { url: String, template: String, token: String, empty: String };

  connect() {
    this.paths = null;
    this.active = -1;
  }

  async load() {
    if (!this.paths) {
      try {
        const response = await fetch(this.urlValue, { headers: { Accept: "application/json" } });
        this.paths = response.ok ? await response.json() : [];
      } catch {
        this.paths = [];
      }
    }
    if (this.inputTarget.value) this.filter();
  }

  filter() {
    const terms = this.inputTarget.value.toLowerCase().split(/\s+/).filter(Boolean);
    if (!terms.length || !this.paths) return this.close();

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
    this.resultsTarget.hidden = false;
    this.inputTarget.setAttribute("aria-expanded", "true");
  }

  item(path) {
    const li = document.createElement("li");
    const link = document.createElement("a");
    link.href = this.templateValue.replace(this.tokenValue, path.split("/").map(encodeURIComponent).join("/"));
    link.textContent = path;
    link.setAttribute("role", "option");
    link.className = "block truncate rounded-lg px-2.5 py-2 font-mono text-[13px] hover:bg-field";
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
    if (event.key === "Escape") return this.close();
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
    this.inputTarget.focus();
  }

  dismiss(event) {
    if (!this.element.contains(event.target)) this.close();
  }

  close() {
    this.resultsTarget.hidden = true;
    this.inputTarget.setAttribute("aria-expanded", "false");
    this.active = -1;
  }
}
