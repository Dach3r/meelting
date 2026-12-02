import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  submit() {
    if (this.element.checkValidity()) this.element.requestSubmit();
  }
}
