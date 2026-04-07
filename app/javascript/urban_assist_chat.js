// Urban Assist: scroll messages, chat input (Enter / send button), sidebar rename UX.
// Garde-fous anti double envoi (Enter + requête Turbo, double clic, IME).

const URBAN_ASSIST_SUBMITTING_ATTR = "data-urban-assist-submitting"

function scrollMessagesToBottom(smooth) {
  const container = document.getElementById("messages-container")
  if (!container) return
  if (smooth) {
    container.scrollTo({ top: container.scrollHeight, behavior: "smooth" })
  } else {
    container.scrollTop = container.scrollHeight
  }
}

function updateSendButtonState() {
  const input = document.getElementById("chat-input")
  const button = document.getElementById("send-btn")
  if (!input || !button) return
  button.disabled = input.value.trim() === ""
}

function isUrbanAssistMessageForm(form) {
  return form instanceof HTMLFormElement && form.querySelector("#chat-input") != null
}

document.addEventListener("turbo:submit-start", (e) => {
  const form = e.target
  if (!isUrbanAssistMessageForm(form)) return

  if (form.getAttribute(URBAN_ASSIST_SUBMITTING_ATTR) === "true") {
    e.preventDefault()
    return
  }

  form.setAttribute(URBAN_ASSIST_SUBMITTING_ATTR, "true")
  const btn = form.querySelector("#send-btn")
  const input = form.querySelector("#chat-input")
  if (btn) btn.disabled = true
  if (input) input.readOnly = true
})

document.addEventListener("turbo:submit-end", (e) => {
  const form = e.target
  if (!isUrbanAssistMessageForm(form)) return

  form.removeAttribute(URBAN_ASSIST_SUBMITTING_ATTR)
  const input = form.querySelector("#chat-input")
  if (input) input.readOnly = false
  updateSendButtonState()
})

document.addEventListener("turbo:load", () => {
  scrollMessagesToBottom(true)
  const input = document.getElementById("chat-input")
  if (input) input.focus()
  updateSendButtonState()
})

document.addEventListener("turbo:render", () => {
  scrollMessagesToBottom(false)
})

document.addEventListener(
  "input",
  (e) => {
    if (e.target?.id === "chat-input") updateSendButtonState()
  },
  true
)

document.addEventListener(
  "keydown",
  (e) => {
    if (e.key !== "Enter" || e.shiftKey) return
    if (e.target?.id !== "chat-input") return
    // Répétition clavier / IME : évite un 2e envoi ou conflit avec la composition
    if (e.repeat) return
    if (e.isComposing || e.keyCode === 229) return

    const form = e.target.closest("form")
    if (!form || !isUrbanAssistMessageForm(form)) return
    if (form.getAttribute(URBAN_ASSIST_SUBMITTING_ATTR) === "true") {
      e.preventDefault()
      return
    }

    e.preventDefault()
    e.stopPropagation()
    form.requestSubmit()
  },
  true
)

document.addEventListener("click", (e) => {
  const btn = e.target.closest(".sidebar__icon-btn[title='Renommer']")
  if (!btn) return

  const item = btn.closest(".sidebar__list-item")
  if (!item) return
  const wrapper = item.querySelector(".sidebar__title-wrapper")
  const input = wrapper?.querySelector(".sidebar__edit-input")
  if (!wrapper || !input) return

  wrapper.classList.add("editing")
  input.focus()
  input.select()
})

document.addEventListener("keydown", (e) => {
  if (e.key !== "Escape") return
  const input = document.querySelector(".sidebar__edit-input:focus")
  if (!input) return
  input.closest(".sidebar__title-wrapper")?.classList.remove("editing")
})
