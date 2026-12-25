import { Controller } from "@hotwired/stimulus"

// Light, dark or device. "Device" is stored as no choice at all, which is also
// how the script in the layout's <head> treats a first visit.
export default class extends Controller {
  static targets = ["option"]

  connect() {
    this.deviceDark = window.matchMedia("(prefers-color-scheme: dark)")
    this.apply = this.apply.bind(this)
    this.deviceDark.addEventListener("change", this.apply)
    this.apply()
  }

  disconnect() {
    this.deviceDark.removeEventListener("change", this.apply)
  }

  optionTargetConnected(option) {
    option.checked = option.value === this.choice
  }

  choose(event) {
    if (event.target.value === "device") localStorage.removeItem("theme")
    else localStorage.setItem("theme", event.target.value)
    this.apply()
  }

  apply() {
    const device = this.deviceDark.matches ? "dark" : "light"
    const theme = this.choice === "device" ? device : this.choice
    document.documentElement.setAttribute("data-theme", theme)
  }

  get choice() {
    return localStorage.getItem("theme") || "device"
  }
}
