(() => {
  const STEPS = [
    {
      key: "look",
      title: "Look",
      prompt:
        "How does your mouth look right now — gums, tongue, teeth, overall color and calm?",
      low: "Dim",
      high: "Clear",
    },
    {
      key: "smell",
      title: "Smell",
      prompt:
        "Breath and mouth scent — clean rain, neutral, or something fighting you?",
      low: "Heavy",
      high: "Clean",
    },
    {
      key: "feel",
      title: "Feel",
      prompt:
        "Sensation — dry, tight, bleeding edge, or soft strength you can hold?",
      low: "Frayed",
      high: "Held",
    },
  ];

  const SYSTEMS = [
    { key: "cardio", name: "Heart", weight: { look: 0.35, smell: 0.4, feel: 0.25 } },
    { key: "inflam", name: "Fire", weight: { look: 0.45, smell: 0.25, feel: 0.3 } },
    { key: "metabolic", name: "Fuel", weight: { look: 0.25, smell: 0.35, feel: 0.4 } },
    { key: "cognitive", name: "Mind", weight: { look: 0.2, smell: 0.3, feel: 0.5 } },
    { key: "hormonal", name: "Tide", weight: { look: 0.3, smell: 0.3, feel: 0.4 } },
  ];

  const intro = document.getElementById("intro");
  const flow = document.getElementById("flow");
  const report = document.getElementById("report");
  const startBtn = document.getElementById("start-btn");
  const backBtn = document.getElementById("back-btn");
  const againBtn = document.getElementById("again-btn");
  const stepLabel = document.getElementById("step-label");
  const stepTitle = document.getElementById("step-title");
  const stepPrompt = document.getElementById("step-prompt");
  const progressBar = document.getElementById("progress-bar");
  const scale = document.querySelector(".scale");
  const chapterEl = document.getElementById("chapter");
  const systemsEl = document.getElementById("systems");
  const reportTitle = document.getElementById("report-title");

  let index = 0;
  const scores = { look: null, smell: null, feel: null };

  function show(view) {
    intro.hidden = view !== "intro";
    flow.hidden = view !== "flow";
    report.hidden = view !== "report";
  }

  function renderStep() {
    const step = STEPS[index];
    stepLabel.textContent = `${index + 1} / ${STEPS.length}`;
    stepTitle.textContent = step.title;
    stepPrompt.textContent = step.prompt;
    progressBar.style.width = `${((index + 1) / STEPS.length) * 100}%`;
    backBtn.hidden = index === 0;

    const buttons = [...scale.querySelectorAll(".scale-btn")];
    buttons.forEach((btn) => {
      const value = Number(btn.dataset.value);
      btn.setAttribute("aria-pressed", scores[step.key] === value ? "true" : "false");
      const label = btn.querySelector("span");
      if (value === 1) label.textContent = step.low;
      else if (value === 5) label.textContent = step.high;
      else label.textContent = "";
    });
  }

  function systemScores() {
    return SYSTEMS.map((system) => {
      const raw =
        scores.look * system.weight.look +
        scores.smell * system.weight.smell +
        scores.feel * system.weight.feel;
      return { ...system, score: Math.round(raw * 10) / 10 };
    });
  }

  function tone(avg) {
    if (avg >= 4.2) return "clear";
    if (avg >= 3.2) return "steady";
    if (avg >= 2.2) return "mixed";
    return "heavy";
  }

  function writeChapter() {
    const avg = (scores.look + scores.smell + scores.feel) / 3;
    const t = tone(avg);
    const weakest = systemScores().slice().sort((a, b) => a.score - b.score)[0];
    const strongest = systemScores().slice().sort((a, b) => b.score - a.score)[0];

    const openings = {
      clear:
        "Today your signals read like quiet steel — clear enough to trust the climb.",
      steady:
        "Today you are mostly held. Not perfect. Real. Enough to build on.",
      mixed:
        "Today is mixed weather in the mouth — information worth listening to, not fearing.",
      heavy:
        "Today the window is fogged. That is information, not a verdict. We hold you here.",
    };

    const bodies = {
      clear: `Look ${scores.look}, smell ${scores.smell}, feel ${scores.feel}. ${strongest.name} is carrying strength. Keep the rituals that got you here — sleep, water, the unglamorous floss of discipline.`,
      steady: `Look ${scores.look}, smell ${scores.smell}, feel ${scores.feel}. ${strongest.name} is your ally; ${weakest.name} is asking for a little more love. One small experiment beats a speech.`,
      mixed: `Look ${scores.look}, smell ${scores.smell}, feel ${scores.feel}. ${weakest.name} is the soft alarm. Not panic — attention. Hold sand: change one thing before tomorrow’s check-in.`,
      heavy: `Look ${scores.look}, smell ${scores.smell}, feel ${scores.feel}. ${weakest.name} wants care. Drink water. Soft brush. Earlier night. If this repeats, bring it to a human clinician — we do not play doctor.`,
    };

    const closings = {
      clear: "Health opens the gate. You already pushed it ajar.",
      steady: "Mad money means nothing if the body can’t hold it. You’re tending the vessel.",
      mixed: "Ask why this pattern showed up. Then build the smallest fix.",
      heavy: "Imagine and love anyway. Tomorrow we look again.",
    };

    chapterEl.innerHTML = `
      <p>${openings[t]}</p>
      <p>${bodies[t]}</p>
      <p>${closings[t]}</p>
    `;

    reportTitle.textContent =
      t === "clear" ? "Clear." : t === "steady" ? "Held." : t === "mixed" ? "Listen." : "Hold.";

    systemsEl.innerHTML = systemScores()
      .map(
        (s) => `
        <div class="system-row">
          <span class="name">${s.name}</span>
          <span class="meter" aria-hidden="true"><span style="width:${(s.score / 5) * 100}%"></span></span>
          <span class="score">${s.score.toFixed(1)}</span>
        </div>`
      )
      .join("");

    const entry = {
      at: new Date().toISOString(),
      scores: { ...scores },
      tone: t,
      systems: systemScores(),
    };
    try {
      const prev = JSON.parse(localStorage.getItem("darkhorse.health") || "[]");
      prev.unshift(entry);
      localStorage.setItem("darkhorse.health", JSON.stringify(prev.slice(0, 30)));
    } catch (_) {
      /* ignore quota / private mode */
    }
  }

  startBtn.addEventListener("click", () => {
    index = 0;
    scores.look = scores.smell = scores.feel = null;
    show("flow");
    renderStep();
  });

  backBtn.addEventListener("click", () => {
    if (index === 0) return;
    index -= 1;
    renderStep();
  });

  scale.addEventListener("click", (event) => {
    const btn = event.target.closest(".scale-btn");
    if (!btn) return;
    const step = STEPS[index];
    scores[step.key] = Number(btn.dataset.value);
    renderStep();

    window.setTimeout(() => {
      if (index < STEPS.length - 1) {
        index += 1;
        renderStep();
      } else {
        writeChapter();
        show("report");
      }
    }, 180);
  });

  againBtn.addEventListener("click", () => {
    index = 0;
    scores.look = scores.smell = scores.feel = null;
    show("flow");
    renderStep();
  });
})();
