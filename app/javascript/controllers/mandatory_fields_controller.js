// app/javascript/controllers/mandatory_fields_controller.js

import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["conditional"]

  connect() {
    this.submitButton = this.element.querySelector('button[type="submit"]')
    this.hoverDiv = this.element.querySelector(".hover-div")

    this.mandatoryFields = Array.from(
      this.element.querySelectorAll('[data-mandatory-input="true"]')
    )

    this.managedSections = this.conditionalTargets.filter(
      section => section.classList.contains("hidden")
    )

    this.allValid = true
    this.mandatoryFields.forEach(field => {
      field.addEventListener('input', () => this.checkField(field))
      field.addEventListener('change', () => this.checkField(field))
      if (!this.validateField(field)) this.allValid = false
    })

    this.toggleButtonState(this.allValid)
  }

  checkField(field) {
    const isValid = this.validateField(field)
    this.allValid = isValid
      ? this.mandatoryFields.every(f => this.validateField(f))
      : false
    this.toggleButtonState(this.allValid)
  }

  refresh() {
    this.allValid = this.mandatoryFields.every(field => this.validateField(field))
    this.toggleButtonState(this.allValid)
  }

  validateField(field) {
    if (field.disabled) {
      field.classList.remove("border-red-500", "border-2", "focus:ring-red-500")
      field.classList.add("border-gray-200", "focus:ring-blue-700")
      return true
    }

    if (this.mandatoryWaived(field)) {
      field.classList.remove("border-red-500", "border-2", "focus:ring-red-500")
      field.classList.add("border-gray-200", "focus:ring-blue-700")
      return true
    }

    const raw = field.dataset.condition || ""
    const parts = raw.split(";").filter(Boolean)

    let isValid = true
    for (const part of parts) {
      const [rule, value] = part.split(":")
      const fn = this[rule]
      if (!fn) continue
      if (!fn.call(this, field.value, value)) { isValid = false; break }
    }

    if (isValid) {
      field.classList.add("border-gray-200", "focus:ring-blue-700")
      field.classList.remove("border-red-500", "border-2", "focus:ring-red-500")
    } else {
      field.classList.add("border-red-500", "border-2", "focus:ring-red-500")
      field.classList.remove("border-gray-200", "focus:ring-blue-700")
    }

    return isValid
  }

  mandatoryWaived(field) {
    const selector = field.dataset.mandatoryUnless
    if (!selector) return false
    return !!this.element.querySelector(selector)
  }

  length(value, expectedLength) { return value.length >= expectedLength }
  min(value, minValue) { return parseInt(value) >= parseInt(minValue) }
  max(value, maxValue) { return parseInt(value) <= parseInt(maxValue) }
  presence(value, _) { return value != null && value.toString().trim() !== "" }
  date_min(value, minValue) { return value ? value >= minValue : false }
  date_max(value, maxValue) { return value ? value <= maxValue : false }

  toggleButtonState(isEnabled) {
    if (!this.submitButton) return

    this.submitButton.disabled = !isEnabled

    if (isEnabled) {
      this.submitButton.classList.remove("text-gray-500", "cursor-not-allowed", "opacity-50")
      if (this.hoverDiv) this.hoverDiv.classList.add("hover:bg-green-200")
    } else {
      this.submitButton.classList.add("text-gray-500", "cursor-not-allowed", "opacity-50")
      if (this.hoverDiv) this.hoverDiv.classList.remove("hover:bg-green-200")
    }

    this.managedSections.forEach(section => {
      section.classList.toggle("hidden", !isEnabled)
    })
  }
}