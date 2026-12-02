import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = ["query", "item", "empty"];

  filter() {
    const query = this.queryTarget.value.trim().toLocaleLowerCase();
    let visible = 0;
    this.itemTargets.forEach((item) => {
      const match = item.dataset.name.includes(query);
      item.hidden = !match;
      if (match) visible += 1;
    });
    this.emptyTarget.hidden = visible > 0;
  }

  ignoreEnter(event) {
    event.preventDefault();
  }
}
