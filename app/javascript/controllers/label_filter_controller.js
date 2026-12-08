import { Controller } from "@hotwired/stimulus";

let keepOpen = false;

export default class extends Controller {
  connect() {
    this.element.open = keepOpen;
    keepOpen = false;
  }

  disconnect() {
    keepOpen = this.element.open;
  }
}
