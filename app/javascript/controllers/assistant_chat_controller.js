import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["chatBox", "input", "sendButton", "quickButton", "clearButton"]
  static values = {
    url: { type: String, default: "/assistant/chat" },
    storageKey: { type: String, default: "ai_portfolio_assistant_chat_v1" },
    maxMessages: { type: Number, default: 80 },
    turnstileRequired: { type: Boolean, default: false }
  }

  connect() {
    this.sending = false
    sessionStorage.removeItem(this.storageKeyValue)
  }

  async send(event) {
    event?.preventDefault()
    if (this.sending) return

    const message = this.inputTarget.value.trim()
    if (!message) return
    this.sending = true

    this.#addMessage("Vous", message)
    this.inputTarget.value = ""
    this.#setPendingState(true)

    try {
      const turnstileToken = this.#turnstileToken()
      if (this.turnstileRequiredValue && !turnstileToken) {
        this.#addMessage("IA", "Valide la verification anti-abus avant d'envoyer ton message.")
        return
      }

      const res = await fetch(this.urlValue, {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          Accept: "application/json",
          "X-CSRF-Token": this.#csrfToken()
        },
        credentials: "same-origin",
        body: JSON.stringify({ message, turnstile_token: turnstileToken })
      })

      let data = {}
      try { data = await res.json() } catch (_) {}

      if (!res.ok) {
        this.#addMessage("IA", data.reply || `Erreur HTTP ${res.status}`)
        return
      }

      this.#addMessage("IA", data.reply || "Je n'ai pas pu répondre pour le moment.")
    } catch (_) {
      this.#addMessage("IA", "Une erreur est survenue. Reessaie dans quelques secondes.")
    } finally {
      this.#resetTurnstile()
      this.sending = false
      this.#setPendingState(false)
      this.inputTarget.focus()
    }
  }

  quickSend(event) {
    const message = event.currentTarget.dataset.assistantChatQuickMessageParam
    if (!message) return
    this.inputTarget.value = message
    this.send()
  }

  clearHistory() {
    this.chatBoxTarget.innerHTML = ""
    sessionStorage.removeItem(this.storageKeyValue)
    this.inputTarget.focus()
  }

  // -- Private --

  #addMessage(sender, text) {
    this.#renderBubble(sender, text)
    this.#persistHistory()
  }

  #renderBubble(sender, text) {
    const msgDiv = document.createElement("div")
    msgDiv.className = sender === "IA"
      ? "assistant-message assistant-message--ai"
      : "assistant-message assistant-message--user"
    msgDiv.innerHTML =
      `<span class="assistant-message__label">${this.#escapeHtml(sender)}</span>` +
      `<p class="assistant-message__bubble">${this.#escapeHtml(text)}</p>`
    this.chatBoxTarget.appendChild(msgDiv)
    this.chatBoxTarget.scrollTop = this.chatBoxTarget.scrollHeight
  }

  #persistHistory() {
    const items = []
    this.chatBoxTarget.querySelectorAll(".assistant-message").forEach((el) => {
      const label = el.querySelector(".assistant-message__label")?.textContent?.trim()
      const bubble = el.querySelector(".assistant-message__bubble")
      if (!bubble) return
      const text = bubble.textContent ?? ""
      if (label === "Vous" || label === "IA") items.push({ sender: label, text })
    })
    sessionStorage.setItem(
      this.storageKeyValue,
      JSON.stringify(items.slice(-this.maxMessagesValue))
    )
  }

  #setPendingState(isPending) {
    this.sendButtonTarget.disabled = isPending
    this.sendButtonTarget.textContent = isPending ? "Envoi..." : "Envoyer"
    this.inputTarget.disabled = isPending
    this.quickButtonTargets.forEach(b => { b.disabled = isPending })
  }

  #escapeHtml(text) {
    return String(text)
      .replaceAll("&", "&amp;")
      .replaceAll("<", "&lt;")
      .replaceAll(">", "&gt;")
      .replaceAll('"', "&quot;")
      .replaceAll("'", "&#39;")
  }

  #csrfToken() {
    return document.querySelector('meta[name="csrf-token"]')?.getAttribute("content") || ""
  }

  #turnstileToken() {
    return this.element.querySelector('[name="cf-turnstile-response"]')?.value || ""
  }

  #resetTurnstile() {
    if (window.turnstile && this.element.querySelector(".cf-turnstile")) {
      window.turnstile.reset()
    }
  }
}
