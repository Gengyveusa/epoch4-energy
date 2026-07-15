import { describe, it, expect } from "vitest";
import {
  ScienceEngine,
  defaultEngine,
  BODY_SYSTEMS,
  ORAL_SIGNALS,
  SIGNAL_SENSE,
  type SignalReading,
} from "./scienceEngine";

describe("ScienceEngine", () => {
  it("produces all-zero, all-systems output with no signals", () => {
    const result = defaultEngine.assess([]);
    expect(result.length).toBe(BODY_SYSTEMS.length);
    expect(result.every((r) => r.score === 0)).toBe(true);
  });

  it("raises cardiovascular with cited rationale on gum bleeding", () => {
    const result = defaultEngine.assess([{ signal: "gumBleeding", severity: 1 }]);
    const cardio = result.find((r) => r.system === "cardiovascular")!;
    expect(cardio.score).toBeGreaterThan(0);
    expect(cardio.rationales.length).toBeGreaterThan(0);
    expect(cardio.citations.length).toBeGreaterThan(0);
  });

  it("scales score with severity", () => {
    const low = defaultEngine.assess([{ signal: "gumBleeding", severity: 0.3 }]).find((r) => r.system === "cardiovascular")!;
    const high = defaultEngine.assess([{ signal: "gumBleeding", severity: 1 }]).find((r) => r.system === "cardiovascular")!;
    expect(high.score).toBeGreaterThan(low.score);
  });

  it("keeps all scores within 0..1", () => {
    const all: SignalReading[] = ORAL_SIGNALS.map((signal) => ({ signal, severity: 1 }));
    const result = defaultEngine.assess(all);
    expect(result.every((r) => r.score >= 0 && r.score <= 1)).toBe(true);
  });

  it("sorts assessments by score descending", () => {
    const result = defaultEngine.assess([
      { signal: "gumRecession", severity: 1 },
      { signal: "gumBleeding", severity: 0.2 },
    ]);
    const scores = result.map((r) => r.score);
    expect(scores).toEqual([...scores].sort((a, b) => b - a));
  });

  it("classifies bands by score", () => {
    const engine = new ScienceEngine();
    // A single mild signal stays calm.
    const calm = engine.assess([{ signal: "gumBleeding", severity: 0.05 }]).find((r) => r.system === "cardiovascular")!;
    expect(calm.band).toBe("Looking calm");
    // A single strong signal is only "worth watching" — one signal shouldn't max a system.
    const watch = engine.assess([{ signal: "gumBleeding", severity: 1 }]).find((r) => r.system === "cardiovascular")!;
    expect(watch.band).toBe("Worth watching");
    // Multiple converging signals escalate to "worth a closer look".
    const attn = engine
      .assess([
        { signal: "gumRedness", severity: 1 },
        { signal: "cankerSores", severity: 1 },
        { signal: "tongueCoating", severity: 1 },
      ])
      .find((r) => r.system === "inflammatoryImmune")!;
    expect(attn.band).toBe("Worth a closer look");
  });

  it("does not attach strong rationales to very mild signals", () => {
    const cardio = defaultEngine.assess([{ signal: "gumBleeding", severity: 0.1 }]).find((r) => r.system === "cardiovascular")!;
    expect(cardio.rationales.length).toBe(0);
  });

  it("maps senses for the tri-sensory model", () => {
    expect(SIGNAL_SENSE.halitosisVSC).toBe("smell");
    expect(SIGNAL_SENSE.dryMouth).toBe("feel");
    expect(SIGNAL_SENSE.gumRedness).toBe("look");
  });
});
