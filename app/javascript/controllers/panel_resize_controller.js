import { Controller } from "@hotwired/stimulus";

const KEY = "file_tree_width";

export default class extends Controller {
  static values = { min: { type: Number, default: 300 }, max: { type: Number, default: 640 } };

  connect() {
    const saved = Number(this.#read());

    if (saved) this.#apply(saved);
  }

  start(event) {
    event.preventDefault();
    this.element.setPointerCapture(event.pointerId);
    this.left = this.#panel.getBoundingClientRect().left;
    this.element.dataset.dragging = "";
    document.body.style.userSelect = "none";
  }

  move(event) {
    if (!("dragging" in this.element.dataset)) return;

    this.#apply(event.clientX - this.left);
  }

  stop(event) {
    if (!("dragging" in this.element.dataset)) return;

    delete this.element.dataset.dragging;
    document.body.style.userSelect = "";
    this.element.releasePointerCapture(event.pointerId);
    this.#write(this.#width());
  }

  key(event) {
    const step = { ArrowLeft: -16, ArrowRight: 16 }[event.key];
    if (!step) return;

    event.preventDefault();
    this.#apply(this.#width() + step);
    this.#write(this.#width());
  }

  reset() {
    document.documentElement.style.removeProperty("--file-tree-width");
    this.#write("");
    this.#sync(this.minValue);
  }

  get #panel() {
    return this.element.previousElementSibling;
  }

  #width() {
    return Math.round(this.#panel.getBoundingClientRect().width);
  }

  #apply(width) {
    const limit = Math.min(this.maxValue, this.element.parentElement.clientWidth * 0.6);
    const clamped = Math.max(this.minValue, Math.min(width, limit));

    document.documentElement.style.setProperty("--file-tree-width", `${clamped}px`);
    this.#sync(clamped);
  }

  #sync(width) {
    this.element.setAttribute("aria-valuenow", Math.round(width));
  }

  #read() {
    try {
      return localStorage.getItem(KEY);
    } catch {
      return null;
    }
  }

  #write(value) {
    try {
      localStorage.setItem(KEY, value);
    } catch {}
  }
}
