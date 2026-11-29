import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = ["input", "tree", "results", "result", "empty", "error"];
  static values = { url: String, fileUrl: String };

  connect() {
    this.filter();
  }

  disconnect() {
    this.request?.abort();
    this.request = null;
  }

  filter() {
    const query = this.inputTarget.value.trim().toLowerCase();
    this.treeTarget.hidden = Boolean(query);
    this.resultsTarget.hidden = !query;
    this.emptyTarget.hidden = true;
    this.errorTarget.hidden = true;

    if (!query) {
      this.resultsTarget.replaceChildren();
      return;
    }

    if (!this.paths) {
      if (!this.request) this.load();
      return;
    }

    const rows = document.createDocumentFragment();
    for (const path of this.paths) {
      if (!path.toLowerCase().includes(query)) continue;
      const row = this.resultTarget.content.cloneNode(true);
      const link = row.querySelector("a");
      const encodedPath = path.split("/").map(encodeURIComponent).join("/");
      link.href = this.fileUrlValue.replace("__path__", () => encodedPath);
      link.title = path;
      link.querySelector("span").textContent = path;
      rows.append(row);
    }

    this.emptyTarget.hidden = rows.hasChildNodes();
    this.resultsTarget.replaceChildren(rows);
  }

  async load() {
    const request = new AbortController();
    this.request = request;
    try {
      const response = await fetch(this.urlValue, {
        headers: { Accept: "application/json" },
        signal: request.signal,
      });
      if (!response.ok) throw new Error("Could not load repository paths");
      this.paths = await response.json();
      if (!request.signal.aborted) this.filter();
    } catch {
      if (!request.signal.aborted && this.inputTarget.value.trim()) {
        this.errorTarget.hidden = false;
      }
    } finally {
      if (this.request === request) this.request = null;
    }
  }
}
