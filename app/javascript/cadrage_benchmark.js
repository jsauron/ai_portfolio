const BESOINS = [
  "Comptes multi-contacts", "Tarifs négociés par compte", "Workflow validation commandes",
  "Devis en ligne", "Catalogue B2B enrichi", "Gestion des retours B2B",
  "Portail self-service", "EDI / Commandes automatiques", "Factures & avoirs",
  "Multi-sites / Multi-langues", "Moteur de recherche avancé (Algolia)", "Analytics & reporting"
];

/** Clés alignées sur FramingBenchmarkService::CRITERIA (pondération serveur). */
const CRITERES = [
  { id: "b2b_native", label: "Maturité B2B native", default: 25 },
  { id: "pim_ecosystem", label: "Écosystème PIM / contenu", default: 15 },
  { id: "erp_integration", label: "Intégration ERP / middleware", default: 20 },
  { id: "time_to_market", label: "Time-to-market & agilité", default: 15 },
  { id: "tco", label: "TCO / licensing", default: 15 }
];

const CRIT_COLORS = [
  "var(--blue)", "var(--violet)", "var(--rose)", "#F59E0B", "#10B981"
];

let selectedBesoins = new Set();
let selectedPim = "akeneo";
const weights = {};

function csrfToken() {
  return document.querySelector('meta[name="csrf-token"]')?.getAttribute("content");
}

function turnstileRequired() {
  return document.querySelector('[data-turnstile-required="true"]') != null;
}

function turnstileToken() {
  return document.querySelector('[name="cf-turnstile-response"]')?.value || "";
}

function resetTurnstile() {
  if (window.turnstile && document.querySelector(".cf-turnstile")) {
    window.turnstile.reset();
  }
}

function sleep(ms) {
  return new Promise((r) => setTimeout(r, ms));
}

function budgetToBand(value) {
  const v = (value || "").toString();
  if (v === "small") return 2;
  if (v === "mid") return 3;
  if (v === "large") return 4;
  if (v === "enterprise") return 5;
  return 3;
}

function pimPlannedFromChip(pim) {
  const s = (pim || "").toString().toLowerCase();
  return !(s === "none" || s === "non" || s === "aucun" || s === "");
}

function initBesoins() {
  const grid = document.getElementById("besoinsGrid");
  if (!grid || grid.dataset.built === "1") return;
  grid.dataset.built = "1";
  BESOINS.forEach((b) => {
    const el = document.createElement("div");
    el.className = "check-item";
    el.innerHTML = `<div class="cb-box"></div>${b}`;
    el.addEventListener("click", () => {
      el.classList.toggle("checked");
      if (el.classList.contains("checked")) selectedBesoins.add(b);
      else selectedBesoins.delete(b);
    });
    grid.appendChild(el);
  });
}

function initSliders() {
  const container = document.getElementById("sliderContainer");
  if (!container || container.dataset.built === "1") return;
  container.dataset.built = "1";
  CRITERES.forEach((c) => {
    weights[c.id] = c.default;
    const row = document.createElement("div");
    row.className = "slider-item";
    row.innerHTML = `
      <label>${c.label}</label>
      <input type="range" id="slider_${c.id}" min="0" max="50" value="${c.default}"
        style="--pct:${c.default * 2}%">
      <div class="slider-val" id="val_${c.id}">${c.default}%</div>`;
    container.appendChild(row);
    const input = row.querySelector(`#slider_${c.id}`);
    input.addEventListener("input", () => updateSlider(c.id, input.value));
  });
}

function updateSlider(id, val) {
  weights[id] = parseInt(val, 10);
  const valEl = document.getElementById(`val_${id}`);
  if (valEl) valEl.textContent = `${val}%`;
  const slider = document.getElementById(`slider_${id}`);
  if (slider) slider.style.setProperty("--pct", `${parseInt(val, 10) * 2}%`);
  const total = Object.values(weights).reduce((a, b) => a + b, 0);
  const warn = document.getElementById("sliderWarning");
  if (warn) warn.style.display = total > 100 ? "block" : "none";
}

function initPim() {
  const row = document.getElementById("pimOptions");
  if (!row || row.dataset.bound === "1") return;
  row.dataset.bound = "1";
  row.querySelectorAll(".pim-chip").forEach((chip) => {
    chip.addEventListener("click", () => {
      row.querySelectorAll(".pim-chip").forEach((c) => c.classList.remove("selected"));
      chip.classList.add("selected");
      selectedPim = chip.dataset.val;
    });
  });
}

function updateStepUI(active) {
  [1, 2, 3, 4].forEach((i) => {
    const el = document.getElementById(`step${i}`);
    if (!el) return;
    el.className = "step-dot";
    if (i < active) el.classList.add("done");
    else if (i === active) el.classList.add("active");
  });
}

/** Payload POST /framing/analyze (clé benchmark, aligné strong params). */
function buildAnalyzePayload() {
  const secteur = document.getElementById("secteur").value;
  const ca = document.getElementById("ca").value;
  const pctDigital = document.getElementById("pctDigital").value;
  const nbComptes = document.getElementById("nbComptes").value;
  const erp = document.getElementById("erp").value;
  const crm = document.getElementById("crm").value;
  const budget = document.getElementById("budget").value;
  const currentPlatform = document.getElementById("currentPlatform").value;
  const besoins = Array.from(selectedBesoins);

  const w = {};
  CRITERES.forEach((c) => {
    w[c.id] = weights[c.id] ?? c.default;
  });

  return {
    benchmark: {
      secteur,
      ca,
      pctDigital,
      nbComptes,
      currentPlatform,
      budget,
      budget_band: budgetToBand(budget),
      besoins,
      weights: w,
      stack: {
        erp,
        crm,
        pim_planned: pimPlannedFromChip(selectedPim)
      }
    }
  };
}

/** Score serveur sur échelle ~1–5 → affichage /100 (cohérent avec l’ancienne UI). */
function scoreToDisplay100(weighted) {
  const n = Number(weighted);
  if (Number.isNaN(n)) return 0;
  return Math.round(n * 20 * 10) / 10;
}

function normalizeCriterionCell(raw) {
  if (raw != null && typeof raw === "object" && !Array.isArray(raw) && "score" in raw) {
    return {
      score: Number(raw.score),
      reason: raw.reason || "",
      source_doc: raw.source_doc || null
    };
  }
  const num = Number(raw);
  return {
    score: Number.isNaN(num) ? 0 : num,
    reason: "",
    source_doc: null
  };
}

function criteriaOrderFromDetail(detail, solutionName) {
  const row = detail && detail[solutionName];
  if (row && typeof row === "object") {
    const keys = Object.keys(row);
    const ordered = [];
    CRITERES.forEach((c) => {
      if (keys.includes(c.id)) ordered.push(c.id);
    });
    keys.forEach((k) => {
      if (!ordered.includes(k)) ordered.push(k);
    });
    return ordered.map((id) => {
      const def = CRITERES.find((c) => c.id === id);
      return { id, label: def ? def.label : id };
    });
  }
  return CRITERES.map((c) => ({ id: c.id, label: c.label }));
}

function verdictFromDetail(detailRow) {
  if (!detailRow || typeof detailRow !== "object") return "";
  const parts = [];
  Object.values(detailRow).forEach((cell) => {
    const n = normalizeCriterionCell(cell);
    if (n.reason && n.reason !== "Pas de données") parts.push(n.reason);
  });
  const t = parts.slice(0, 3).join(" ");
  return t || "Synthèse basée sur les scores pondérés côté serveur.";
}

function sourceDisplayLabel(source) {
  const s = (source || "").toString();
  if (s === "rag+llm") return "RAG + IA";
  if (s === "deterministic+llm_reco") return "Scoring déterministe + reco IA";
  return "Scoring déterministe";
}

function clearAnalyzeChrome(panel) {
  panel.querySelectorAll(".benchmark-source-tag, .benchmark-citations, .benchmark-analyze-error").forEach((el) => el.remove());
}

function renderSourceAndCitations(panel, data) {
  const recoBox = document.getElementById("recoBox");
  if (!recoBox) return;

  const tag = document.createElement("div");
  tag.className = "benchmark-source-tag";
  tag.textContent = sourceDisplayLabel(data.source);
  recoBox.insertAdjacentElement("afterend", tag);

  const cites = Array.isArray(data.citations) ? data.citations : [];
  if (cites.length === 0) return;

  const box = document.createElement("div");
  box.className = "benchmark-citations";
  box.innerHTML = `<div class="benchmark-citations__label">Sources documentaires</div>
    <ul class="benchmark-citations__list">
      ${cites.map((c) => {
        const title = escapeHtml(c.doc_title || "Document");
        const url = c.source_url ? escapeHtml(c.source_url) : "";
        const ex = escapeHtml((c.excerpt || "").toString());
        const link = url
          ? `<a href="${url}" target="_blank" rel="noopener noreferrer">${title}</a>`
          : title;
        return `<li><span class="benchmark-citations__title">${link}</span>
          ${ex ? `<span class="benchmark-citations__excerpt">${ex}</span>` : ""}</li>`;
      }).join("")}
    </ul>`;
  tag.insertAdjacentElement("afterend", box);
}

function escapeHtml(s) {
  const d = document.createElement("div");
  d.textContent = s;
  return d.innerHTML;
}

function showAnalyzeError(message) {
  const panel = document.getElementById("resultsPanel");
  const cards = document.getElementById("scoreCards");
  if (!panel || !cards) return;

  panel.classList.add("visible");
  cards.innerHTML = "";
  clearAnalyzeChrome(panel);

  const err = document.createElement("div");
  err.className = "benchmark-analyze-error";
  err.setAttribute("role", "alert");
  err.innerHTML = `<p><strong>Analyse indisponible</strong></p><p>${escapeHtml(message)}</p>`;
  cards.appendChild(err);

  document.getElementById("recoTitle").textContent = "";
  document.getElementById("recoText").textContent = "";
}

async function postAnalyze() {
  const payload = buildAnalyzePayload();
  const token = turnstileToken();
  if (turnstileRequired() && !token) {
    throw new Error("Valide la verification anti-abus avant de lancer l'analyse.");
  }
  if (token) payload.turnstile_token = token;

  const res = await fetch("/framing/analyze", {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      Accept: "application/json",
      "X-CSRF-Token": csrfToken() || ""
    },
    credentials: "same-origin",
    body: JSON.stringify(payload)
  });

  const data = await res.json().catch(() => ({}));
  if (!res.ok) {
    const msg = data.error || data.detail || res.statusText || "Erreur réseau";
    throw new Error(typeof msg === "string" ? msg : "Erreur serveur");
  }
  if (data.error) throw new Error(data.error);
  return data;
}

function renderResultsFromServer(data) {
  const panel = document.getElementById("resultsPanel");
  const cards = document.getElementById("scoreCards");
  if (!panel || !cards) return;

  cards.innerHTML = "";
  clearAnalyzeChrome(panel);

  const scoresObj = data.scores && typeof data.scores === "object" ? data.scores : {};
  const detail = data.detail && typeof data.detail === "object" ? data.detail : {};
  const ranked = Object.entries(scoresObj)
    .map(([name, v]) => [name, Number(v)])
    .filter(([, v]) => !Number.isNaN(v))
    .sort((a, b) => b[1] - a[1]);

  const sect = document.getElementById("secteur");
  const sectLabel = sect ? sect.options[sect.selectedIndex].text : "";
  document.getElementById("resultsTitle").textContent = `Benchmark — ${sectLabel}`;
  document.getElementById("resultsSubtitle").textContent =
    `${ranked.length} solution${ranked.length > 1 ? "s" : ""} analysée${ranked.length > 1 ? "s" : ""} · Score pondéré (échelle normalisée /100) · ERP: ${document.getElementById("erp").value.replace(/_/g, " ")} · CRM: ${document.getElementById("crm").value}`;

  ranked.forEach(([name, weighted], i) => {
    const rank = i + 1;
    const card = document.createElement("div");
    card.className = `score-card rank-${Math.min(rank, 5)}`;

    const detailRow = detail[name] || {};
    const critOrder = criteriaOrderFromDetail(detail, name);

    const critBarsHTML = critOrder.map((c, ci) => {
      const cell = normalizeCriterionCell(detailRow[c.id]);
      const barPct = Math.min(100, Math.max(0, cell.score * 20));
      const color = CRIT_COLORS[ci % CRIT_COLORS.length];
      return `<div class="crit-row">
        <div class="crit-label">${escapeHtml(c.label)}</div>
        <div class="crit-bar-outer">
          <div class="crit-bar-inner" style="width:0%;background:${color}" data-target="${barPct}%"></div>
        </div>
        <div class="crit-val">${Number(cell.score).toFixed(1)}/5</div>
      </div>`;
    }).join("");

    const total100 = scoreToDisplay100(weighted);
    const barTotalPct = Math.min(100, Math.max(0, total100));

    card.innerHTML = `
      <div class="score-card-header">
        <div class="rank-badge">${rank}</div>
        <div class="score-card-name">
          <h4>${escapeHtml(name)}</h4>
        </div>
        <div class="score-total">
          <div class="score-num">${total100}</div>
          <div class="score-max">/100</div>
        </div>
      </div>
      <div class="score-bar-outer">
        <div class="score-bar-inner" style="width:0%" data-target="${barTotalPct}%"></div>
      </div>
      <div class="score-card-body ${rank === 1 ? "open" : ""}">
        <div class="criteria-bars">${critBarsHTML}</div>
        <div class="verdict">${escapeHtml(verdictFromDetail(detailRow))}</div>
      </div>`;

    const header = card.querySelector(".score-card-header");
    header.addEventListener("click", () => toggleCard(header));

    cards.appendChild(card);
  });

  const recoTitle = data.reco_title || "Recommandation";
  const recoText = (data.reco || "").toString();
  document.getElementById("recoTitle").textContent = recoTitle;
  document.getElementById("recoText").innerHTML = recoText.replace(/\*\*(.*?)\*\*/g, "<strong>$1</strong>");

  renderSourceAndCitations(panel, data);

  panel.classList.add("visible");

  requestAnimationFrame(() => {
    setTimeout(() => {
      document.querySelectorAll(".score-bar-inner[data-target]").forEach((el) => {
        el.style.width = el.dataset.target;
      });
      document.querySelectorAll(".crit-bar-inner[data-target]").forEach((el) => {
        el.style.width = el.dataset.target;
      });
    }, 100);
  });
}

function toggleCard(header) {
  const body = header.parentElement.querySelector(".score-card-body");
  body.classList.toggle("open");
}

async function launchBenchmark() {
  document.getElementById("formPanel").style.display = "none";
  document.getElementById("loadingPanel").classList.add("visible");
  updateStepUI(3);

  const steps = ["ls1", "ls2", "ls3", "ls4"];
  for (let i = 0; i < steps.length; i++) {
    await sleep(800 + i * 600);
    const el = document.getElementById(steps[i]);
    if (el) el.classList.add("visible");
    if (i > 0) {
      const prev = document.getElementById(steps[i - 1]);
      if (prev) prev.classList.add("done");
    }
  }
  await sleep(700);
  const last = document.getElementById(steps[steps.length - 1]);
  if (last) last.classList.add("done");

  try {
    const data = await postAnalyze();
    await sleep(400);
    document.getElementById("loadingPanel").classList.remove("visible");
    renderResultsFromServer(data);
    updateStepUI(4);
  } catch (e) {
    await sleep(400);
    document.getElementById("loadingPanel").classList.remove("visible");
    showAnalyzeError(e.message || "Une erreur est survenue.");
    updateStepUI(4);
  } finally {
    resetTurnstile();
  }
}

function resetForm() {
  document.getElementById("resultsPanel").classList.remove("visible");
  document.getElementById("loadingPanel").classList.remove("visible");
  document.getElementById("formPanel").style.display = "block";
  document.querySelectorAll(".loading-step").forEach((el) => {
    el.classList.remove("visible", "done");
  });
  updateStepUI(1);
  window.scrollTo({ top: 0, behavior: "smooth" });
}

function exportResults() {
  window.print();
}

function bindCadrageBenchmarkUi() {
  const root = document.querySelector(".cadrage-benchmark");
  if (!root) return;

  const launch = document.getElementById("btnLaunch");
  if (launch && launch.dataset.bound !== "1") {
    launch.dataset.bound = "1";
    launch.addEventListener("click", (e) => {
      e.preventDefault();
      launchBenchmark();
    });
  }

  const secondary = document.querySelector(".results-actions .btn-secondary");
  if (secondary && secondary.dataset.bound !== "1") {
    secondary.dataset.bound = "1";
    secondary.addEventListener("click", (e) => {
      e.preventDefault();
      resetForm();
    });
  }

  const primary = document.querySelector(".results-actions .btn-primary");
  if (primary && primary.dataset.bound !== "1") {
    primary.dataset.bound = "1";
    primary.addEventListener("click", (e) => {
      e.preventDefault();
      exportResults();
    });
  }
}

function initCadrageBenchmark() {
  if (!document.querySelector(".cadrage-benchmark")) return;
  initBesoins();
  initSliders();
  initPim();
  updateStepUI(1);
  bindCadrageBenchmarkUi();
}

document.addEventListener("turbo:load", initCadrageBenchmark);
document.addEventListener("DOMContentLoaded", initCadrageBenchmark);
if (document.readyState !== "loading") initCadrageBenchmark();
