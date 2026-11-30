import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = ["input", "option", "hint"];
  static values = { template: String, never: String, locale: String };

  pick(event) {
    const days = event.currentTarget.dataset.days;
    this.optionTargets.forEach((option) => option.setAttribute("aria-pressed", option === event.currentTarget));

    if (days === "") {
      this.inputTarget.value = "";
      this.hintTarget.textContent = this.neverValue;
      this.hintTarget.toggleAttribute("data-never", true);
      return;
    }

    this.hintTarget.toggleAttribute("data-never", false);
    const date = new Date();
    date.setDate(date.getDate() + Number(days));
    this.inputTarget.value = date.toISOString();
    const formatted = new Intl.DateTimeFormat(this.localeValue, { dateStyle: "long" }).format(date);
    this.hintTarget.textContent = this.templateValue.replace("%{date}", formatted);
  }
}
