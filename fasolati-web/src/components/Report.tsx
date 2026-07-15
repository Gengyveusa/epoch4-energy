import { useState } from "react";
import { defaultEngine, SYSTEM_LABEL } from "../lib/scienceEngine";
import { vitalsScore, type CheckIn } from "../lib/types";
import { SystemRadar } from "./SystemRadar";

interface Props {
  checkIn: CheckIn;
  onToggleCare: (itemId: string) => void;
  onBack: () => void;
  fresh?: boolean;
}

export function Report({ checkIn, onToggleCare, onBack, fresh }: Props) {
  const [copied, setCopied] = useState(false);
  const assessments = defaultEngine.assess(checkIn.readings);
  const score = vitalsScore(checkIn);

  function bandColor(band: string): string {
    if (band === "Looking calm") return "var(--green)";
    if (band === "Worth watching") return "var(--yellow)";
    return "var(--orange)";
  }

  function handoffText(): string {
    const lines = [
      `Fasolati check-in — ${new Date(checkIn.createdAt).toLocaleString()}`,
      `Oral vitals: ${score}/100 (look ${pct(checkIn.lookScore)}, smell ${pct(checkIn.smellScore)}, feel ${pct(checkIn.feelScore)})`,
      "",
    ];
    for (const a of assessments.filter((x) => x.score > 0.05)) {
      lines.push(`• ${SYSTEM_LABEL[a.system]}: ${a.band} (${Math.round(a.score * 100)}%)`);
      if (a.rationales[0]) lines.push(`  ${a.rationales[0]}`);
    }
    lines.push("", "Educational self-tracking from Fasolati — not a diagnosis.");
    return lines.join("\n");
  }

  async function share() {
    const text = handoffText();
    try {
      if (navigator.share) {
        await navigator.share({ title: "Fasolati check-in", text });
        return;
      }
    } catch {
      /* fall through to clipboard */
    }
    try {
      await navigator.clipboard.writeText(text);
      setCopied(true);
      setTimeout(() => setCopied(false), 2500);
    } catch {
      /* ignore */
    }
  }

  return (
    <div>
      <div className="topbar">
        <button className="link" onClick={onBack}>{fresh ? "Done" : "Back"}</button>
        <button className="iconbtn" onClick={share}>{copied ? "Copied ✓" : "Share ⇪"}</button>
      </div>

      <div className="row" style={{ marginBottom: 12 }}>
        <div>
          <div style={{ fontSize: 20, fontWeight: 700 }}>
            {new Date(checkIn.createdAt).toLocaleDateString(undefined, { weekday: "long", month: "short", day: "numeric" })}
          </div>
          <div className="faint">{checkIn.narrativeIsAI ? "AI-written narrative" : "On-device reading"}</div>
        </div>
        <span className="pill">Vitals {score}</span>
      </div>

      <div className="card narrative">
        {checkIn.narrative.split("\n\n").map((p, i) => (
          <p key={i}>{p}</p>
        ))}
      </div>

      <div className="section-title">Where your mouth reaches</div>
      <div className="card">
        <SystemRadar scores={assessments.map((a) => ({ label: SYSTEM_LABEL[a.system], score: a.score }))} />
      </div>

      <div className="section-title">The signals behind it</div>
      <div className="card">
        {assessments.filter((a) => a.score > 0.05).length === 0 && (
          <p className="muted" style={{ margin: 0 }}>No meaningful systemic signals today — a calm reading.</p>
        )}
        {assessments
          .filter((a) => a.score > 0.05)
          .map((a) => (
            <details className="system" key={a.system}>
              <summary>
                <span style={{ fontWeight: 600 }}>{SYSTEM_LABEL[a.system]}</span>
                <span className="faint">{a.band}</span>
              </summary>
              <div className="bar" style={{ margin: "8px 0" }}>
                <div style={{ width: `${a.score * 100}%`, background: bandColor(a.band) }} />
              </div>
              {a.rationales.map((r, i) => (
                <div key={i}>
                  <div className="why">{r}</div>
                  {a.citations[i] && <div className="cite">{a.citations[i]}</div>}
                </div>
              ))}
            </details>
          ))}
      </div>

      <div className="section-title">Your adaptive care plan</div>
      <div className="card">
        <p className="faint" style={{ marginTop: 0 }}>
          Small experiments. Your next check-in measures whether they helped.
        </p>
        {checkIn.carePlan.map((item) => (
          <button
            key={item.id}
            className="list-item"
            style={{ cursor: "pointer" }}
            onClick={() => onToggleCare(item.id)}
          >
            <span>{item.done ? "☑︎ " : "☐ "}{item.text}</span>
          </button>
        ))}
      </div>

      <p className="disclaimer">
        Fasolati is an educational wellness tool, not a medical device, and does not diagnose disease.
        Share anything that concerns you with your dentist or physician.
      </p>
    </div>
  );
}

function pct(v: number): string {
  return `${Math.round(v * 100)}%`;
}
