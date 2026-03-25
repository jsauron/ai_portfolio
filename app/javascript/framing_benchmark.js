function csrfToken() {
  return document.querySelector('meta[name="csrf-token"]')?.getAttribute("content");
}

function collectPayload() {
  const weights = {};
  document.querySelectorAll(".fb-weight").forEach((el) => {
    weights[el.dataset.criterion] = parseInt(el.value, 10);
  });
  const needs = Array.from(document.querySelectorAll('#besoinsGrid input[name="need"]:checked')).map((el) => el.value);
  return {
    benchmark: {
      profile: {
        sector: document.getElementById("fb-sector")?.value,
        digital_pct: parseInt(document.getElementById("fb-digital")?.value || "0", 10),
        revenue_band: document.getElementById("fb-revenue")?.value
      },
      stack: {
        ecommerce: document.getElementById("fb-ec")?.value,
        erp: document.getElementById("fb-erp")?.value,
        crm: document.getElementById("fb-crm")?.value,
        pim_planned: document.getElementById("fb-pim")?.checked || false
      },
      needs,
      weights,
      budget_band: parseInt(document.getElementById("fb-budget")?.value || "3", 10)
    }
  };
}

function bindOutputs() {
  const digital = document.getElementById("fb-digital");
  const digitalOut = document.getElementById("fb-digital-out");
  if (digital && digitalOut) {
    digital.addEventListener("input", () => {
      digitalOut.textContent = digital.value;
    });
  }
  const budget = document.getElementById("fb-budget");
  const budgetOut = document.getElementById("fb-budget-out");
  if (budget && budgetOut) {
    budget.addEventListener("input", () => {
      budgetOut.textContent = budget.value;
    });
  }
  document.querySelectorAll(".fb-weight").forEach((el) => {
    const out = document.querySelector(`.fb-weight-out[data-for="${el.dataset.criterion}"]`);
    if (!out) return;
    el.addEventListener("input", () => {
      out.textContent = el.value;
    });
  });
}

async function launchBenchmark() {
  const btn = document.getElementById("framing-launch");
  const resultEl = document.getElementById("benchmark-result");
  const scoresEl = document.getElementById("benchmark-result-scores");
  const recoEl = document.getElementById("benchmark-result-reco");
  const sourceEl = document.getElementById("benchmark-result-source");
  if (!btn || !resultEl) return;

  btn.disabled = true;
  btn.textContent = "Analyse…";
  try {
    const res = await fetch("/framing/analyze", {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        Accept: "application/json",
        "X-CSRF-Token": csrfToken() || ""
      },
      credentials: "same-origin",
      body: JSON.stringify(collectPayload())
    });
    const data = await res.json();
    if (!res.ok) {
      scoresEl.textContent = "";
      recoEl.textContent = data.error || data.detail || ("Erreur HTTP " + res.status);
      sourceEl.textContent = "";
      resultEl.hidden = false;
      return;
    }
    scoresEl.textContent = JSON.stringify(data.scores, null, 2);
    recoEl.textContent = data.reco || "";
    sourceEl.textContent = data.source ? `Source : ${data.source}` : "";
    resultEl.hidden = false;
  } catch (e) {
    recoEl.textContent = "Erreur réseau ou serveur.";
    resultEl.hidden = false;
  } finally {
    btn.disabled = false;
    btn.textContent = "Lancer l’analyse";
  }
}

function initFraming() {
  if (!document.getElementById("framing-launch")) return;
  bindOutputs();
}

if (!window.__framingBenchmarkClick) {
  window.__framingBenchmarkClick = true;
  document.addEventListener("click", (e) => {
    if (e.target && e.target.id === "framing-launch") {
      e.preventDefault();
      launchBenchmark();
    }
  });
}

document.addEventListener("turbo:load", initFraming);
document.addEventListener("DOMContentLoaded", initFraming);
if (document.readyState !== "loading") initFraming();
