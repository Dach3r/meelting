import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  apply({ currentTarget: { value } }) {
    const root = document.documentElement;

    if (value === "system") {
      delete root.dataset.theme;
    } else {
      root.dataset.theme = value;
    }
  }
}
