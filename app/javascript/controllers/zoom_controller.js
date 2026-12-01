import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  apply({ currentTarget: { value } }) {
    document.documentElement.dataset.zoom = value;
  }
}
