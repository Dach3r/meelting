import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  connect() {
    this.update();
  }

  update() {
    const article = this.element.parentElement;
    const naturalTop = article.getBoundingClientRect().top + article.clientTop;
    const tabsTop = this.element.getBoundingClientRect().top;

    this.element.toggleAttribute("data-stuck", tabsTop - naturalTop > 0.5);
  }
}
