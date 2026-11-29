import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = ["toggle"];
  static values = { cookie: String };

  toggle() {
    const collapsed = this.element.toggleAttribute("data-collapsed");
    const label = collapsed ? this.toggleTarget.dataset.labelShow : this.toggleTarget.dataset.labelHide;

    this.toggleTarget.setAttribute("aria-expanded", !collapsed);
    this.toggleTarget.setAttribute("aria-label", label);
    document.cookie = `${this.cookieValue}=${collapsed ? 1 : 0}; path=/; max-age=31536000; samesite=lax`;
  }
}
