import { Controller } from "@hotwired/stimulus";

const LIMIT = 20;

export default class extends Controller {
  static targets = [
    "trigger",
    "dialog",
    "input",
    "results",
    "preview",
    "previewPath",
    "previewCommit",
    "previewCode",
    "fileIcon",
  ];
  static values = {
    url: String,
    template: String,
    previewTemplate: String,
    token: String,
    empty: String,
    noPreview: String,
    lastChange: String,
  };

  connect() {
    this.paths = null;
    this.active = -1;
    this.previews = new Map();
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
      const response = await fetch(this.urlValue, {
        headers: { Accept: "application/json" },
      });
      this.paths = response.ok ? await response.json() : [];
    } catch {
      this.paths = [];
    }
  }

  filter() {
    if (!this.paths) return;
    const terms = this.inputTarget.value
      .toLowerCase()
      .split(/\s+/)
      .filter(Boolean);
    this.terms = terms;

    const matches = this.paths
      .filter((path) =>
        terms.every((term) => path.toLowerCase().includes(term)),
      )
      .sort(
        (a, b) =>
          this.score(a, terms) - this.score(b, terms) || a.length - b.length,
      )
      .slice(0, LIMIT);
    this.render(matches);
  }

  score(path, terms) {
    const name = path.slice(path.lastIndexOf("/") + 1).toLowerCase();
    return terms.every((term) => name.includes(term)) ? 0 : 1;
  }

  render(matches) {
    this.resultsTarget.replaceChildren(
      ...(matches.length
        ? matches.map((path) => this.item(path, this.terms))
        : [this.emptyItem()]),
    );
    this.active = matches.length ? 0 : -1;
    this.highlight();
  }

  item(path, terms) {
    const li = document.createElement("li");
    const link = document.createElement("a");
    link.href = this.pathUrl(this.templateValue, path);
    link.dataset.path = path;
    link.setAttribute("role", "option");
    link.className =
      "flex items-center gap-2.5 rounded-lg px-2.5 py-2 font-mono text-[13px] text-muted hover:bg-field";

    const tile = document.createElement("span");
    const extension = this.extension(path);
    if (extension) tile.textContent = extension;
    else tile.append(this.fileIconTarget.content.cloneNode(true));
    tile.className =
      "grid size-7 flex-none place-items-center rounded-lg bg-field text-[10px] font-bold text-muted";

    const name = document.createElement("span");
    name.className = "min-w-0 truncate text-ink";
    name.append(...this.highlighted(path, terms));

    link.append(tile, name);
    li.append(link);
    return li;
  }

  pathUrl(template, path) {
    return template.replace(
      this.tokenValue,
      path.split("/").map(encodeURIComponent).join("/"),
    );
  }

  extension(path) {
    const name = path.slice(path.lastIndexOf("/") + 1);
    const dot = name.lastIndexOf(".");
    return dot > 0 ? name.slice(dot + 1, dot + 4) : "";
  }

  highlighted(path, terms) {
    const marked = new Set();
    const lower = path.toLowerCase();
    terms.forEach((term) => {
      const at = lower.indexOf(term);
      if (at >= 0) for (let i = at; i < at + term.length; i++) marked.add(i);
    });

    const nodes = [];
    let run = "";
    let runMarked = false;
    const flush = () => {
      if (!run) return;
      if (runMarked) {
        const mark = document.createElement("span");
        mark.className = "text-ring";
        mark.textContent = run;
        nodes.push(mark);
      } else {
        nodes.push(document.createTextNode(run));
      }
      run = "";
    };
    [...path].forEach((char, i) => {
      const isMarked = marked.has(i);
      if (isMarked !== runMarked) flush();
      runMarked = isMarked;
      run += char;
    });
    flush();
    return nodes;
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
      link.classList.toggle("outline", selected);
      link.classList.toggle("outline-1", selected);
      link.classList.toggle("outline-line", selected);
      link.setAttribute("aria-selected", selected);
      if (selected) link.scrollIntoView({ block: "nearest" });
    });
    this.showPreview(this.links()[this.active]?.dataset.path);
  }

  async showPreview(path) {
    this.previewPath = path;
    if (!path) return this.paintPreview(null, null);

    if (!this.previews.has(path)) {
      try {
        const response = await fetch(
          this.pathUrl(this.previewTemplateValue, path),
          { headers: { Accept: "application/json" } },
        );
        this.previews.set(path, response.ok ? await response.json() : null);
      } catch {
        this.previews.set(path, null);
      }
    }
    if (this.previewPath === path)
      this.paintPreview(path, this.previews.get(path));
  }

  paintPreview(path, data) {
    this.previewPathTarget.textContent = path || "";
    this.previewCommitTarget.replaceChildren();
    this.previewCodeTarget.replaceChildren();
    if (!path) return;

    if (data?.commit) {
      const { gitmoji, type, description } = data.commit;
      this.previewCommitTarget.append(`${this.lastChangeValue} `);
      const text = document.createElement("span");
      text.className = "font-mono text-ink";
      text.textContent = [gitmoji, type, description].filter(Boolean).join(" ");
      this.previewCommitTarget.append(text);
    }

    if (!data?.lines.length) {
      const empty = document.createElement("div");
      empty.className = "px-[18px] font-sans text-sm text-muted";
      empty.textContent = this.noPreviewValue;
      this.previewCodeTarget.append(empty);
      return;
    }

    data.lines.forEach((line, i) => {
      const row = document.createElement("div");
      row.className = "flex gap-3.5 px-[18px] whitespace-pre";
      const number = document.createElement("span");
      number.className =
        "w-[18px] flex-none text-right text-muted/70 select-none";
      number.textContent = i + 1;
      const code = document.createElement("span");
      code.textContent = line;
      row.append(number, code);
      this.previewCodeTarget.append(row);
    });
  }

  links() {
    return Array.from(this.resultsTarget.querySelectorAll("a"));
  }

  shortcut(event) {
    if (event.key !== "t" || event.metaKey || event.ctrlKey || event.altKey)
      return;
    const target = event.target;
    if (
      target.isContentEditable ||
      ["INPUT", "TEXTAREA", "SELECT"].includes(target.tagName)
    )
      return;

    event.preventDefault();
    this.open();
  }

  backdrop(event) {
    if (event.target === this.dialogTarget) this.dialogTarget.close();
  }

  reset() {
    this.inputTarget.value = "";
    this.resultsTarget.replaceChildren();
    this.paintPreview(null, null);
    this.active = -1;
  }

  disconnect() {
    if (this.dialogTarget.open) this.dialogTarget.close();
  }
}
