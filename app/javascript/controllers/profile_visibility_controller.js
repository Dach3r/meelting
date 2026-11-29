import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = ["select", "description"];

  connect() {
    this.update();
  }

  update() {
    this.descriptionTarget.textContent = this.selectTarget.selectedOptions[0].dataset.description;
  }
}
