import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = ["source", "destination", "frame"];
  static values = { url: String };

  check() {
    const query = new URLSearchParams({
      source_branch: this.sourceTarget.value,
      target_branch: this.destinationTarget.value,
    });
    const url = `${this.urlValue}?${query}`;

    this.frameTarget.replaceChildren();
    if (this.frameTarget.getAttribute("src") === url) this.frameTarget.reload();
    else this.frameTarget.src = url;
  }
}
