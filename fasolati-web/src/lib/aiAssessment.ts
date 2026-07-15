import {
  defaultEngine,
  type OralSignal,
  type SignalReading,
  type SystemAssessment,
} from "./scienceEngine";
import type { CarePlanItem } from "./types";

export interface AssessInputs {
  readings: SignalReading[];
  lookScore: number;
  smellScore: number;
  feelScore: number;
  priorVitalsIndex?: number;
}

export interface AssessResult {
  systems: SystemAssessment[];
  narrative: string;
  isAI: boolean;
  carePlan: Omit<CarePlanItem, "id" | "done">[];
}

function fmt(v: number): string {
  return v.toFixed(2);
}

export function offlineNarrative(inputs: AssessInputs, systems: SystemAssessment[]): string {
  const lines: string[] = [];
  if (inputs.priorVitalsIndex != null) {
    const now = (inputs.lookScore + inputs.smellScore + inputs.feelScore) / 3;
    const delta = now - inputs.priorVitalsIndex;
    if (Math.abs(delta) < 0.05) lines.push("Your oral vitals are holding steady since your last check-in.");
    else if (delta < 0) lines.push("Good news — your oral vitals eased since last time, a sign things are settling.");
    else lines.push("Your oral vitals ticked up since last time, so this is a good moment to pay attention.");
  } else {
    lines.push("This is your first chapter. Here's what your mouth is saying today.");
  }

  const top = systems[0];
  if (top && top.score >= 0.25 && top.rationales[0]) {
    lines.push(
      `The signal drawing the most attention points toward your ${labelLower(top)} system. ${top.rationales[0]}`,
    );
  } else {
    lines.push("Nothing is standing out strongly today — a calm reading across the board.");
  }

  lines.push(
    "This is educational, not a diagnosis. If something here concerns you, share it with your dentist or doctor.",
  );
  return lines.join("\n\n");
}

function labelLower(a: SystemAssessment): string {
  return a.system === "cognitive" ? "cognitive / brain" : a.system;
}

export function carePlanFor(readings: SignalReading[]): Omit<CarePlanItem, "id" | "done">[] {
  const present = new Map<OralSignal, number>();
  for (const r of readings) present.set(r.signal, Math.max(present.get(r.signal) ?? 0, r.severity));
  const plan: Omit<CarePlanItem, "id" | "done">[] = [];

  if ((present.get("gumBleeding") ?? 0) >= 0.34 || (present.get("gumRedness") ?? 0) >= 0.34) {
    plan.push({ text: "Floss gently along the gumline morning and night; note if bleeding lessens by next check-in.", targetSignal: "gumBleeding" });
  }
  if ((present.get("plaqueBiofilm") ?? 0) >= 0.34 || (present.get("tongueCoating") ?? 0) >= 0.34) {
    plan.push({ text: "Add tongue scraping to your routine and brush for a full two minutes.", targetSignal: "tongueCoating" });
  }
  if ((present.get("halitosisVSC") ?? 0) >= 0.34) {
    plan.push({ text: "Hydrate through the day and try an alcohol-free antibacterial rinse; re-check breath in a few days.", targetSignal: "halitosisVSC" });
  }
  if ((present.get("dryMouth") ?? 0) >= 0.34) {
    plan.push({ text: "Increase water intake and limit caffeine; a persistent dry mouth is worth mentioning to a professional.", targetSignal: "dryMouth" });
  }
  if (plan.length === 0) {
    plan.push({ text: "Keep your routine steady: brush twice, floss once, and check in again next week." });
  }
  return plan;
}

export function offline(inputs: AssessInputs): AssessResult {
  const systems = defaultEngine.assess(inputs.readings);
  return {
    systems,
    narrative: offlineNarrative(inputs, systems),
    isAI: false,
    carePlan: carePlanFor(inputs.readings),
  };
}

export async function assess(
  inputs: AssessInputs,
  apiKey: string | null,
  model: string,
): Promise<AssessResult> {
  const base = offline(inputs);
  if (!apiKey) return base;
  try {
    const narrative = await aiNarrative(inputs, base.systems, apiKey, model);
    return { ...base, narrative, isAI: true };
  } catch {
    return base;
  }
}

async function aiNarrative(
  inputs: AssessInputs,
  systems: SystemAssessment[],
  apiKey: string,
  model: string,
): Promise<string> {
  const systemsSummary = systems
    .slice(0, 5)
    .map((s) => `${s.system}: score ${fmt(s.score)} (${s.band}). ${s.rationales[0] ?? ""}`)
    .join("\n");

  const systemPrompt =
    "You are a careful, warm wellness guide for Fasolati, an app that reads the mouth as a window to whole-body health. " +
    "Write a short, second-person narrative 'chapter' (3 short paragraphs max) describing what today's oral check-in suggests. " +
    "Ground every claim in the provided system scores and rationales — do NOT invent associations. Be encouraging and specific. " +
    "You are NOT diagnosing; use hedged language ('may', 'can be associated with') and end by suggesting the user discuss anything " +
    "concerning with their dentist or doctor. No lists, no markdown headers — flowing prose only.";

  const userPrompt =
    `Tri-sensory scores (0-1, higher = more attention): look ${fmt(inputs.lookScore)}, smell ${fmt(inputs.smellScore)}, feel ${fmt(inputs.feelScore)}.\n` +
    `Prior vitals index: ${inputs.priorVitalsIndex != null ? fmt(inputs.priorVitalsIndex) : "none (first check-in)"}.\n\n` +
    `Grounded system assessment:\n${systemsSummary}`;

  const res = await fetch("https://api.openai.com/v1/chat/completions", {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      Authorization: `Bearer ${apiKey}`,
    },
    body: JSON.stringify({
      model,
      temperature: 0.5,
      messages: [
        { role: "system", content: systemPrompt },
        { role: "user", content: userPrompt },
      ],
    }),
  });
  if (!res.ok) throw new Error(`AI ${res.status}`);
  const data = await res.json();
  const content: string | undefined = data?.choices?.[0]?.message?.content;
  if (!content) throw new Error("empty");
  return content.trim();
}
