import { useEffect, useMemo, useState } from "react";
import { SYSTEM_LABEL } from "./lib/scienceEngine";
import { loadCheckIns, saveCheckIns } from "./lib/storage";
import { vitalsIndex, vitalsScore, type CheckIn } from "./lib/types";
import { CheckInFlow } from "./components/CheckInFlow";
import { Report } from "./components/Report";
import { Settings } from "./components/Settings";

type View =
  | { name: "timeline" }
  | { name: "checkin" }
  | { name: "report"; id: string; fresh: boolean }
  | { name: "settings" };

export function App() {
  const [checkIns, setCheckIns] = useState<CheckIn[]>([]);
  const [view, setView] = useState<View>({ name: "timeline" });

  useEffect(() => {
    setCheckIns(loadCheckIns());
  }, []);

  function persist(next: CheckIn[]) {
    setCheckIns(next);
    saveCheckIns(next);
  }

  const priorIndex = useMemo(
    () => (checkIns.length ? vitalsIndex(checkIns[0]) : undefined),
    [checkIns],
  );

  function handleComplete(checkIn: CheckIn) {
    persist([checkIn, ...checkIns]);
    setView({ name: "report", id: checkIn.id, fresh: true });
  }

  function toggleCare(checkInId: string, itemId: string) {
    persist(
      checkIns.map((c) =>
        c.id === checkInId
          ? { ...c, carePlan: c.carePlan.map((i) => (i.id === itemId ? { ...i, done: !i.done } : i)) }
          : c,
      ),
    );
  }

  function deleteCheckIn(id: string) {
    persist(checkIns.filter((c) => c.id !== id));
  }

  if (view.name === "checkin") {
    return (
      <div className="app">
        <CheckInFlow priorVitalsIndex={priorIndex} onComplete={handleComplete} onCancel={() => setView({ name: "timeline" })} />
      </div>
    );
  }

  if (view.name === "settings") {
    return (
      <div className="app">
        <Settings onClose={() => setView({ name: "timeline" })} />
      </div>
    );
  }

  if (view.name === "report") {
    const checkIn = checkIns.find((c) => c.id === view.id);
    if (!checkIn) {
      setView({ name: "timeline" });
      return null;
    }
    return (
      <div className="app">
        <Report
          checkIn={checkIn}
          fresh={view.fresh}
          onToggleCare={(itemId) => toggleCare(checkIn.id, itemId)}
          onBack={() => setView({ name: "timeline" })}
        />
      </div>
    );
  }

  return (
    <div className="app">
      <div className="topbar">
        <div className="brand">
          <span className="dot" />
          Fasolati
        </div>
        <div style={{ display: "flex", gap: 8 }}>
          <button className="iconbtn" onClick={() => setView({ name: "settings" })}>⚙︎</button>
          <button className="btn" onClick={() => setView({ name: "checkin" })}>New check-in</button>
        </div>
      </div>

      {checkIns.length === 0 ? (
        <div className="empty">
          <div className="big">👄</div>
          <h2>Your mouth has a story</h2>
          <p className="muted" style={{ maxWidth: 380, margin: "0 auto 20px" }}>
            A 30-second check-in — look, smell, feel — starts the first chapter and connects it to your
            whole-body health.
          </p>
          <button className="btn" onClick={() => setView({ name: "checkin" })}>Start your first check-in</button>
        </div>
      ) : (
        <>
          <div className="section-title">Latest chapter</div>
          <LatestCard checkIn={checkIns[0]} onOpen={() => setView({ name: "report", id: checkIns[0].id, fresh: false })} />

          {checkIns.length > 1 && (
            <>
              <div className="section-title">Earlier</div>
              {checkIns.slice(1).map((c) => (
                <div key={c.id} className="row" style={{ gap: 8 }}>
                  <button className="list-item" onClick={() => setView({ name: "report", id: c.id, fresh: false })}>
                    <span>
                      <strong>{new Date(c.createdAt).toLocaleDateString(undefined, { month: "short", day: "numeric" })}</strong>
                      <span className="faint" style={{ marginLeft: 8 }}>
                        {c.systemScores[0] ? SYSTEM_LABEL[c.systemScores[0].system] : ""}
                      </span>
                    </span>
                    <span className="badge">
                      <span className="swatch" style={{ background: vitalsColor(c) }} />
                      Vitals {vitalsScore(c)}
                    </span>
                  </button>
                  <button className="iconbtn" title="Delete" onClick={() => deleteCheckIn(c.id)}>🗑</button>
                </div>
              ))}
            </>
          )}
        </>
      )}
    </div>
  );
}

function vitalsColor(c: CheckIn): string {
  const idx = vitalsIndex(c);
  if (idx < 0.25) return "var(--green)";
  if (idx < 0.55) return "var(--yellow)";
  return "var(--orange)";
}

function LatestCard({ checkIn, onOpen }: { checkIn: CheckIn; onOpen: () => void }) {
  return (
    <button className="card" style={{ display: "block", width: "100%", textAlign: "left", cursor: "pointer", color: "inherit" }} onClick={onOpen}>
      <div className="row" style={{ marginBottom: 8 }}>
        <strong>{new Date(checkIn.createdAt).toLocaleDateString(undefined, { month: "short", day: "numeric", year: "numeric" })}</strong>
        <span className="badge">
          <span className="swatch" style={{ background: vitalsColor(checkIn) }} />
          Vitals {vitalsScore(checkIn)}
        </span>
      </div>
      {checkIn.systemScores[0] && (
        <div className="faint" style={{ marginBottom: 6 }}>
          Most attention: {SYSTEM_LABEL[checkIn.systemScores[0].system]}
        </div>
      )}
      <div className="muted" style={{ lineHeight: 1.5, display: "-webkit-box", WebkitLineClamp: 3, WebkitBoxOrient: "vertical", overflow: "hidden" }}>
        {checkIn.narrative.split("\n\n")[0]}
      </div>
    </button>
  );
}
