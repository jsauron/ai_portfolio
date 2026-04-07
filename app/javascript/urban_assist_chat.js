// Urban Assist: scroll messages, chat input (Enter / send button), sidebar rename UX.
// Uses event delegation where possible so Turbo navigations do not stack duplicate listeners.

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
    e.preventDefault()
    e.target.closest("form")?.requestSubmit()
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
