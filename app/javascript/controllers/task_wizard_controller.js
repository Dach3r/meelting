import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"

export default class extends Controller {
  static targets = ["step", "railItem", "previousButton", "nextButton", "submit", "title", "review", "revision"]
  static values = { draftUrl: String, revision: Number }

  connect() {
    this.saving = false
    this.revision = Math.max(this.revisionValue, Number(this.revisionTarget.value) || 0)
    const initialStep = this.stepTargets.find((step) => step.dataset.active === "true")
    if (initialStep) this.stepTargets.forEach((step) => { step.hidden = step !== initialStep })
    this.update()
  }

  nextRevision() {
    this.revision = Math.max(Date.now() * 1000, this.revision + 1)
    this.revisionTarget.value = String(this.revision)
    return this.revision
  }

  async saveStep(step) {
    if (this.saving) return false

    const values = new URLSearchParams(new FormData(this.element))
    values.set("revision", this.nextRevision())
    for (const name of ["authenticity_token", "draft_revision"]) {
      values.delete(name)
    }

    this.saving = true
    this.element.setAttribute("aria-busy", "true")
    this.nextButtonTarget.querySelector("button").disabled = true
    this.previousButtonTarget.querySelector("button").disabled = true
    try {
      const response = await fetch(this.draftUrlValue.replace("STEP", step), {
        method: "PATCH",
        body: values,
        headers: { "X-CSRF-Token": document.querySelector('meta[name="csrf-token"]').content },
        redirect: "error"
      })
      return response.ok
    } catch {
      return false
    } finally {
      this.saving = false
      this.element.removeAttribute("aria-busy")
      this.nextButtonTarget.querySelector("button").disabled = false
      this.previousButtonTarget.querySelector("button").disabled = false
    }
  }

  async configureProvider(event) {
    if (!this.hasDraftUrlValue || event.metaKey || event.ctrlKey || event.shiftKey || event.altKey) return

    event.preventDefault()
    const url = event.currentTarget.href
    if (await this.saveStep(this.stepTargets[this.activeIndex].dataset.wizardStep)) Turbo.visit(url)
  }

  finishDraft(event) {
    if (this.saving) {
      event.preventDefault()
      return
    }

    if (this.hasDraftUrlValue) this.nextRevision()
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
    this.moveToStep(this.activeIndex - 1)
  }

  next() {
    const index = this.activeIndex
    const invalidField = this.stepTargets[index]?.querySelector(":invalid")
    if (invalidField) {
      invalidField.reportValidity()
      return
    }

    this.moveToStep(index + 1)
  }

  goTo(event) {
    const index = event.params.index
    if (index > this.activeIndex) return

    this.moveToStep(index)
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

  async moveToStep(index) {
    const step = this.stepTargets[index]
    if (!step || index === this.activeIndex) return

    if (this.hasDraftUrlValue) {
      if (!await this.saveStep(step.dataset.wizardStep)) return

      const url = this.draftUrlValue.replace("STEP", step.dataset.wizardStep)
      window.history.replaceState(window.history.state, "", url)
    }
    this.openStep(index)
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
