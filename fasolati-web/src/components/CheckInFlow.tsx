import { useState } from "react";
import { ORAL_SIGNALS, SIGNAL_LABEL, type OralSignal, type SignalReading } from "../lib/scienceEngine";
import { assess } from "../lib/aiAssessment";
import { getApiKey, getModel, uid } from "../lib/storage";
import type { CheckIn } from "../lib/types";

interface Props {
  priorVitalsIndex?: number;
  onComplete: (checkIn: CheckIn) => void;
  onCancel: () => void;
}

const STEPS = ["Look", "Smell", "Feel", "Details"] as const;

export function CheckInFlow({ priorVitalsIndex, onComplete, onCancel }: Props) {
  const [step, setStep] = useState(0);
  const [look, setLook] = useState(0.2);
  const [smell, setSmell] = useState(0.2);
  const [feel, setFeel] = useState(0.2);
  const [severities, setSeverities] = useState<Partial<Record<OralSignal, number>>>({});
  const [generating, setGenerating] = useState(false);

  async function generate() {
    setGenerating(true);
    const readings: SignalReading[] = ORAL_SIGNALS.flatMap((signal) => {
      const v = severities[signal] ?? 0;
      return v > 0.01 ? [{ signal, severity: v }] : [];
    });
    if (look > 0.3) readings.push({ signal: "gumRedness", severity: look * 0.6 });
    if (smell > 0.3) readings.push({ signal: "halitosisVSC", severity: smell });
    if (feel > 0.3) readings.push({ signal: "dryMouth", severity: feel * 0.6 });

    const result = await assess(
      { readings, lookScore: look, smellScore: smell, feelScore: feel, priorVitalsIndex },
      getApiKey(),
      getModel(),
    );

    const checkIn: CheckIn = {
      id: uid(),
      createdAt: new Date().toISOString(),
      lookScore: look,
      smellScore: smell,
      feelScore: feel,
      readings,
      narrative: result.narrative,
      narrativeIsAI: result.isAI,
      systemScores: result.systems.map((s) => ({ system: s.system, score: s.score, topRationale: s.rationales[0] })),
      carePlan: result.carePlan.map((c) => ({ id: uid(), text: c.text, targetSignal: c.targetSignal, done: false })),
    };
    onComplete(checkIn);
  }

  return (
    <div>
      <div className="topbar">
        <button className="link" onClick={onCancel}>Cancel</button>
        <span className="muted">{STEPS[step]}</span>
        <span style={{ width: 48 }} />
      </div>

      <div className="progress">
        <div style={{ width: `${((step + 1) / STEPS.length) * 100}%` }} />
      </div>

      {step === 0 && (
        <SenseStep icon="👀" prompt="How do your gums and teeth look today? Any redness, swelling, or bleeding?" value={look} onChange={setLook} low="Healthy & pink" high="Red / bleeding" />
      )}
      {step === 1 && (
        <SenseStep icon="🌬️" prompt="Breath check. Lick the back of your wrist, let it dry, and smell — or cup your hand and exhale." value={smell} onChange={setSmell} low="Fresh" high="Strong odor" />
      )}
      {step === 2 && (
        <SenseStep icon="✋" prompt="Dryness, sensitivity, soreness, or any change in taste?" value={feel} onChange={setFeel} low="Comfortable" high="Uncomfortable" />
      )}
      {step === 3 && (
        <div className="card">
          <p className="muted" style={{ marginTop: 0 }}>Tap anything you notice. Drag to say how strong it is.</p>
          {ORAL_SIGNALS.map((signal) => {
            const v = severities[signal] ?? 0;
            return (
              <div className="signal-row" key={signal}>
                <div className="row">
                  <span>{SIGNAL_LABEL[signal]}</span>
                  <span className="faint">{v < 0.01 ? "—" : v < 0.4 ? "mild" : v < 0.7 ? "moderate" : "marked"}</span>
                </div>
                <input
                  type="range"
                  min={0}
                  max={1}
                  step={0.01}
                  value={v}
                  onChange={(e) => setSeverities((s) => ({ ...s, [signal]: Number(e.target.value) }))}
                />
              </div>
            );
          })}
        </div>
      )}

      <div className="controls">
        {step > 0 ? (
          <button className="btn secondary" onClick={() => setStep((s) => s - 1)}>Back</button>
        ) : (
          <span />
        )}
        {step < STEPS.length - 1 ? (
          <button className="btn" onClick={() => setStep((s) => s + 1)}>Next</button>
        ) : (
          <button className="btn" onClick={generate} disabled={generating}>
            {generating ? "Reading…" : "See my story"}
          </button>
        )}
      </div>
    </div>
  );
}

function SenseStep({
  icon,
  prompt,
  value,
  onChange,
  low,
  high,
}: {
  icon: string;
  prompt: string;
  value: number;
  onChange: (v: number) => void;
  low: string;
  high: string;
}) {
  return (
    <div className="card sense-step">
      <div className="big">{icon}</div>
      <p style={{ fontSize: 18 }}>{prompt}</p>
      <input type="range" min={0} max={1} step={0.01} value={value} onChange={(e) => onChange(Number(e.target.value))} />
      <div className="slider-label">
        <span>{low}</span>
        <span>{high}</span>
      </div>
    </div>
  );
}
