import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = ["item", "folder", "empty", "input"];

  folderStates = new WeakMap();

  focusFilter(event) {
    if (event.currentTarget.open) this.inputTarget.focus();
  }

  filter(event) {
    const query = event.target.value.trim().toLowerCase();
    const visibleFolders = new Set();
    let matches = 0;

    for (const item of this.itemTargets) {
      const paths = [item.dataset.path, item.dataset.previousPath];
      item.hidden = !paths.some((path) => path?.toLowerCase().includes(query));
      if (item.hidden) continue;

      matches++;
      if (!query) continue;

      let folder = item.parentElement.closest("[data-diff-files-target=folder]");
      while (folder && !visibleFolders.has(folder)) {
        visibleFolders.add(folder);
        folder = folder.parentElement.closest("[data-diff-files-target=folder]");
      }
    }

    for (const folder of this.folderTargets) {
      const details = folder.firstElementChild;
      if (query) {
        if (!this.folderStates.has(details)) this.folderStates.set(details, details.open);
        folder.hidden = !visibleFolders.has(folder);
        if (!folder.hidden) details.open = true;
      } else {
        folder.hidden = false;
        if (this.folderStates.has(details)) details.open = this.folderStates.get(details);
        this.folderStates.delete(details);
      }
    }

    this.emptyTarget.hidden = matches > 0;
  }

  reveal(event) {
    const file = document.getElementById(event.currentTarget.hash.slice(1));
    if (file) file.querySelector(".diff-panel-toggle").open = true;
  }
}
