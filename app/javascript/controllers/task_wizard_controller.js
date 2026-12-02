import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"

export default class extends Controller {
  static targets = ["step", "railItem", "previousButton", "nextButton", "submit", "title", "review", "revision", "draftError"]
  static values = { draftUrl: String, revision: Number }

  connect() {
    this.pendingDraft = null
    this.revision = Math.max(this.revisionValue, Number(this.revisionTarget.value) || 0)
    const initialStep = this.stepTargets.find((step) => step.dataset.active === "true")
    if (initialStep) this.stepTargets.forEach((step) => { step.hidden = step !== initialStep })
    this.update()
    if (this.hasDraftUrlValue) this.restorePendingDraft()
  }

  disconnect() {
    this.flushDraft()
  }

  scheduleSave(event) {
    if (!this.hasDraftUrlValue || (!event.target.name?.startsWith("task[") && event.type !== "task-draft:change")) return

    this.captureDraft()
    clearTimeout(this.saveTimer)
    this.saveTimer = setTimeout(() => this.flushDraft(), 250)
  }

  flushDraft() {
    if (this.pendingDraft) this.saveDraft(this.pendingDraft)
  }

  nextRevision() {
    this.revision = Math.max(Date.now() * 1000, this.revision + 1)
    this.revisionTarget.value = String(this.revision)
    return this.revision
  }

  get draftStorageKey() {
    return `meelting-task-draft:${this.draftUrlValue.split("?")[0]}`
  }

  readPendingDraft() {
    try { return JSON.parse(sessionStorage.getItem(this.draftStorageKey)) } catch { return null }
  }

  storePendingDraft(draft) {
    try {
      if (draft) sessionStorage.setItem(this.draftStorageKey, JSON.stringify(draft))
      else sessionStorage.removeItem(this.draftStorageKey)
    } catch {
      // Server autosave also works when browser storage is unavailable.
    }
  }

  async restorePendingDraft() {
    const draft = this.readPendingDraft()
    if (!draft) return
    if (draft.revision <= this.revision) {
      this.storePendingDraft(null)
      return
    }

    this.revision = draft.revision
    if (await this.saveDraft(draft) && this.revision === draft.revision) {
      Turbo.visit(window.location.href, { action: "replace" })
    }
  }

  captureDraft() {
    const revision = this.nextRevision()
    const values = new URLSearchParams(new FormData(this.element))
    values.set("revision", revision)
    values.delete("authenticity_token")
    values.delete("draft_revision")
    values.delete("publish")
    values.delete("_method")
    const step = this.stepTargets[this.activeIndex].dataset.wizardStep
    const draft = { revision, step, body: values.toString() }
    this.pendingDraft = draft
    this.storePendingDraft(draft)
    return draft
  }

  async saveDraft(draft = this.captureDraft()) {
    clearTimeout(this.saveTimer)
    this.pendingDraft = null
    const { revision, step, body } = draft
    try {
      const response = await fetch(this.draftUrlValue.replace("STEP", step), {
        method: "PATCH",
        body: new URLSearchParams(body),
        headers: { "X-CSRF-Token": document.querySelector('meta[name="csrf-token"]').content },
        keepalive: body.length < 60_000,
        redirect: "error"
      })
      if (!response.ok) throw new Error("Draft save failed")
      if (this.readPendingDraft()?.revision === revision) this.storePendingDraft(null)
      if (this.revision === revision) this.draftErrorTarget.hidden = true
      return true
    } catch {
      if (this.revision === revision) {
        this.pendingDraft = draft
        this.draftErrorTarget.hidden = false
      }
      return false
    }
  }

  async configureProvider(event) {
    if (!this.hasDraftUrlValue || event.metaKey || event.ctrlKey || event.shiftKey || event.altKey) return

    event.preventDefault()
    const url = event.currentTarget.href
    if (await this.saveDraft()) Turbo.visit(url)
  }

  finishDraft() {
    if (!this.hasDraftUrlValue) return

    this.saveDraft()
    this.nextRevision()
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
    if (this.hasDraftUrlValue) {
      const url = this.draftUrlValue.replace("STEP", step.dataset.wizardStep)
      window.history.replaceState(window.history.state, "", url)
      this.saveDraft()
    }
  }
}
