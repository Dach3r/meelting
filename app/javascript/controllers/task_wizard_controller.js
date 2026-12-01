import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["step", "railItem", "previousButton", "nextButton", "submit", "title", "review"]

  connect() {
    const initialStep = this.stepTargets.find((step) => step.dataset.active === "true")
    if (initialStep) this.stepTargets.forEach((step) => { step.hidden = step !== initialStep })
    this.update()
  }

  update() {
    const index = this.activeIndex
    const lastStep = index === this.stepTargets.length - 1

    this.railItemTargets.forEach((item, position) => {
      const state = position === index ? "active" : position < index ? "done" : "pending"
      item.dataset.state = state
      item.setAttribute("aria-disabled", String(position > index))
      if (state === "active") item.setAttribute("aria-current", "step")
      else item.removeAttribute("aria-current")
    })

    if (lastStep && this.hasReviewTarget) {
      this.reviewTarget.querySelectorAll("[data-task-wizard-review]").forEach((value) => {
        value.textContent = this.element.querySelector(`#${value.dataset.taskWizardReview}`).value
      })
      this.reviewTarget.hidden = false
    }

    this.previousButtonTarget.hidden = index <= 0
    this.nextButtonTarget.hidden = index < 0 || lastStep
    this.submitTarget.hidden = !lastStep
    this.submitTarget.querySelector("button").disabled = !lastStep
  }

  previous() {
    this.openStep(this.activeIndex - 1)
  }

  next() {
    const index = this.activeIndex
    const invalidField = this.stepTargets[index]?.querySelector(":invalid")
    if (invalidField) {
      invalidField.reportValidity()
      return
    }

    this.openStep(index + 1)
  }

  goTo(event) {
    const index = event.params.index
    if (index > this.activeIndex) return

    this.openStep(index)
  }

  revealInvalid(event) {
    const field = this.element.querySelector(":invalid")
    if (event.target !== field) return

    const index = this.stepTargets.indexOf(field.closest("[data-task-wizard-target='step']"))
    if (index >= 0 && index !== this.activeIndex) this.openStep(index)

    if (this.hasTitleTarget && field === this.titleTarget) {
      event.preventDefault()
      field.setAttribute("aria-invalid", "true")
      field.focus()
    }
  }

  refreshTitleError() {
    if (!this.titleTarget.validity.valid) return

    this.titleTarget.removeAttribute("aria-invalid")
  }

  get activeIndex() {
    return this.stepTargets.findIndex((step) => !step.hidden)
  }

  openStep(index) {
    const step = this.stepTargets[index]
    if (!step) return

    this.stepTargets.forEach((target) => {
      target.hidden = target !== step
    })
    step.querySelector("h2").focus()
    this.update()
  }
}
