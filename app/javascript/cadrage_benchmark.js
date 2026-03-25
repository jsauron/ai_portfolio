const BESOINS = [
  "Comptes multi-contacts", "Tarifs négociés par compte", "Workflow validation commandes",
  "Devis en ligne", "Catalogue B2B enrichi", "Gestion des retours B2B",
  "Portail self-service", "EDI / Commandes automatiques", "Factures & avoirs",
  "Multi-sites / Multi-langues", "Moteur de recherche avancé (Algolia)", "Analytics & reporting"
];

const CRITERES = [
  { id: "b2b", label: "Maturité B2B native", default: 25 },
  { id: "erp_crm", label: "Intégration ERP/CRM", default: 20 },
  { id: "pim", label: "Connecteur PIM", default: 15 },
  { id: "tco", label: "Budget / TCO", default: 15 },
  { id: "roadmap", label: "Roadmap éditeur", default: 15 },
  { id: "refs", label: "Références secteur", default: 10 }
];

const SOLUTIONS = [
  {
    id: "oro", name: "OroCommerce", tagline: "Natif B2B — open source",
    tags: ["b2b", "partenaire"],
    scores: { b2b: 5, erp_crm: 4, pim: 4, tco: 3, roadmap: 4, refs: 4 },
    note: "Solution la plus mature nativement pour le B2B. Gestion des comptes, tarifs, workflow et devis intégrés de base. Connecteurs Sage X3 disponibles. Courbe d'apprentissage plus élevée mais ROI maximal sur des projets B2B complexes."
  },
  {
    id: "bigcommerce", name: "BigCommerce", tagline: "Open SaaS — partenaire officiel",
    tags: ["saas", "partenaire"],
    scores: { b2b: 4, erp_crm: 4, pim: 4, tco: 4, roadmap: 5, refs: 3 },
    note: "Plateforme Open SaaS très robuste avec un module B2B Edition complet. Excellente roadmap éditeur (Forrester Wave Q2 2022). Intégrations ERP via connecteurs tiers matures. Bon rapport qualité/coût."
  },
  {
    id: "shopify", name: "Shopify Plus", tagline: "B2B features — time-to-market rapide",
    tags: ["saas"],
    scores: { b2b: 3, erp_crm: 3, pim: 3, tco: 4, roadmap: 5, refs: 4 },
    note: "Leader en time-to-market et UX. Les fonctionnalités B2B s'améliorent rapidement mais restent limitées vs besoins complexes (gestion de compte, tarification fine). À privilégier si le besoin B2B est modéré."
  },
  {
    id: "commercetools", name: "commercetools", tagline: "Composable commerce — API-first",
    tags: ["composable"],
    scores: { b2b: 3, erp_crm: 5, pim: 5, tco: 2, roadmap: 5, refs: 3 },
    note: "Architecture MACH maximale : flexibilité et intégrations API-first incomparables. Budget plus élevé (licence + implémentation). Idéal si la roadmap technique vise un écosystème composable à long terme."
  },
  {
    id: "sylius", name: "Sylius", tagline: "Open-source PHP — budget maîtrisé",
    tags: ["open-source"],
    scores: { b2b: 3, erp_crm: 3, pim: 3, tco: 5, roadmap: 3, refs: 2 },
    note: "Framework e-commerce PHP open-source : budget licence nul, flexibilité maximale mais investissement dev important. Pertinent si l'équipe IT interne est structurée et si le budget licence est une contrainte forte."
  }
];

const CRIT_COLORS = [
  "var(--blue)", "var(--violet)", "var(--rose)", "#F59E0B", "#10B981", "#6366F1"
];

let selectedBesoins = new Set();
let selectedPim = "akeneo";
const weights = {};

function csrfToken() {
  return document.querySelector('meta[name="csrf-token"]')?.getAttribute("content");
}

function sleep(ms) {
  return new Promise((r) => setTimeout(r, ms));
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

async function callClaudeAPI(ctx) {
  const res = await fetch("/framing/benchmark_reco", {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      Accept: "application/json",
      "X-CSRF-Token": csrfToken() || ""
    },
    credentials: "same-origin",
    body: JSON.stringify({ context: ctx })
  });

  const data = await res.json().catch(() => ({}));
  if (!res.ok) throw new Error(data.error || res.statusText);

  const text = data.text || "";
  const title = data.title || "";
  if (!text) throw new Error("empty_reco");

  return { title, text };
}

function generateFallbackReco(ctx) {
  const top = ctx.scores[0];
  return {
    title: `${top.name} — Solution recommandée`,
    text: `Sur la base de votre profil (${ctx.erp} + ${ctx.crm}, ${ctx.pctDigital}% CA en ligne, budget ${ctx.budget}), **${top.name}** obtient le meilleur score global avec ${top.totalScore}/100. Sa maturité B2B native répond directement aux enjeux de comptes multi-contacts et de tarification négociée. Point de vigilance : prévoir un accompagnement change management pour les équipes métier lors de la migration depuis ${ctx.currentPlatform}.`
  };
}

function buildContext() {
  const secteur = document.getElementById("secteur").value;
  const ca = document.getElementById("ca").value;
  const pctDigital = document.getElementById("pctDigital").value;
  const nbComptes = document.getElementById("nbComptes").value;
  const erp = document.getElementById("erp").value;
  const crm = document.getElementById("crm").value;
  const budget = document.getElementById("budget").value;
  const currentPlatform = document.getElementById("currentPlatform").value;
  const besoins = Array.from(selectedBesoins);
  const pim = selectedPim;

  const total = Object.values(weights).reduce((a, b) => a + b, 0) || 100;
  const normWeights = {};
  CRITERES.forEach((c) => {
    normWeights[c.id] = weights[c.id] / total;
  });

  const scores = SOLUTIONS.map((sol) => {
    let score = 0;
    CRITERES.forEach((c) => {
      let s = sol.scores[c.id];
      if (c.id === "erp_crm" && erp === "sage_x3" && sol.id === "oro") s = Math.min(5, s + 0.5);
      if (c.id === "erp_crm" && erp === "sap" && sol.id === "commercetools") s = Math.min(5, s + 0.5);
      if (c.id === "tco" && budget === "small" && sol.id === "sylius") s = 5;
      if (c.id === "tco" && budget === "enterprise" && sol.id === "commercetools") s = Math.min(5, s + 1);
      if (c.id === "b2b" && nbComptes === "enterprise" && sol.id === "shopify") s = Math.max(1, s - 1);
      score += s * normWeights[c.id] * 20;
    });
    return { ...sol, totalScore: Math.round(score * 10) / 10, detailScores: sol.scores };
  }).sort((a, b) => b.totalScore - a.totalScore);

  return {
    secteur, ca, pctDigital, nbComptes, erp, crm, budget, currentPlatform, besoins, pim, scores, normWeights
  };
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

  const context = buildContext();

  try {
    const aiResult = await callClaudeAPI(context);
    await sleep(400);
    document.getElementById("loadingPanel").classList.remove("visible");
    renderResults(context.scores, aiResult);
    updateStepUI(4);
  } catch (_e) {
    await sleep(400);
    document.getElementById("loadingPanel").classList.remove("visible");
    const fallback = generateFallbackReco(context);
    renderResults(context.scores, fallback);
    updateStepUI(4);
  }
}

function renderResults(scores, aiResult) {
  const panel = document.getElementById("resultsPanel");
  const cards = document.getElementById("scoreCards");
  cards.innerHTML = "";

  const sect = document.getElementById("secteur");
  const sectLabel = sect.options[sect.selectedIndex].text;
  document.getElementById("resultsTitle").textContent = `Benchmark — ${sectLabel}`;
  document.getElementById("resultsSubtitle").textContent =
    `${scores.length} solutions analysées · Score pondéré sur 100 points · ERP: ${document.getElementById("erp").value.replace("_", " ")} · CRM: ${document.getElementById("crm").value}`;

  scores.slice(0, 5).forEach((sol, i) => {
    const rank = i + 1;
    const card = document.createElement("div");
    card.className = `score-card rank-${rank}`;

    const critBarsHTML = CRITERES.map((c, ci) => {
      const s = sol.detailScores[c.id];
      return `<div class="crit-row">
        <div class="crit-label">${c.label}</div>
        <div class="crit-bar-outer">
          <div class="crit-bar-inner" style="width:0%;background:${CRIT_COLORS[ci]}" data-target="${s * 20}%"></div>
        </div>
        <div class="crit-val">${s}/5</div>
      </div>`;
    }).join("");

    const tagHTML = sol.tags.map((t) => {
      const cls = t === "partenaire" ? "blue" : t === "b2b" ? "violet" : t === "composable" ? "rose" : "";
      return `<span class="tag ${cls}">${t}</span>`;
    }).join(" ");

    card.innerHTML = `
      <div class="score-card-header">
        <div class="rank-badge">${rank}</div>
        <div class="score-card-name">
          <h4>${sol.name} <span style="font-weight:400;font-size:13px;color:var(--gray-mid)">— ${sol.tagline}</span></h4>
          <div style="margin-top:4px">${tagHTML}</div>
        </div>
        <div class="score-total">
          <div class="score-num">${sol.totalScore}</div>
          <div class="score-max">/100</div>
        </div>
      </div>
      <div class="score-bar-outer">
        <div class="score-bar-inner" style="width:0%" data-target="${sol.totalScore}%"></div>
      </div>
      <div class="score-card-body ${rank === 1 ? "open" : ""}">
        <div class="criteria-bars">${critBarsHTML}</div>
        <div class="verdict">${sol.note}</div>
      </div>`;

    const header = card.querySelector(".score-card-header");
    header.addEventListener("click", () => toggleCard(header));

    cards.appendChild(card);
  });

  document.getElementById("recoTitle").textContent = aiResult.title;
  document.getElementById("recoText").innerHTML = aiResult.text.replace(/\*\*(.*?)\*\*/g, "<strong>$1</strong>");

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
