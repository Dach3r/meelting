import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  schedule() {
    this.cancel();
    this.timer = setTimeout(() => this.element.requestSubmit(), 250);
  }

  cancel() {
    clearTimeout(this.timer);
  }

  disconnect() {
    this.cancel();
  }
}
