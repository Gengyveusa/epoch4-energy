import { useState } from "react";
import { getApiKey, getModel, setApiKey, setModel } from "../lib/storage";

export function Settings({ onClose }: { onClose: () => void }) {
  const [key, setKey] = useState(getApiKey() ?? "");
  const [model, setModelState] = useState(getModel());

  function save() {
    setApiKey(key.trim());
    setModel(model.trim());
    onClose();
  }

  return (
    <div>
      <div className="topbar">
        <span className="brand">Settings</span>
        <button className="btn" onClick={save}>Done</button>
      </div>

      <div className="section-title">Privacy</div>
      <div className="card">
        <p style={{ margin: 0 }}>
          🔒 Your check-ins live in this browser only. Nothing is uploaded unless you add an AI key
          (then only the summary text goes to your chosen API) or share a report yourself.
        </p>
      </div>

      <div className="section-title">AI narrative (optional)</div>
      <div className="card">
        <label className="faint">OpenAI-compatible API key</label>
        <input className="field" type="password" value={key} placeholder="sk-…" onChange={(e) => setKey(e.target.value)} />
        <label className="faint" style={{ display: "block", marginTop: 12 }}>Model</label>
        <input className="field" value={model} onChange={(e) => setModelState(e.target.value)} />
        <p className="faint" style={{ marginBottom: 0 }}>
          With a key, Fasolati writes a richer narrative on top of its built-in science engine.
          Without one, the science engine writes the narrative itself — the dashboard works fully offline.
        </p>
      </div>

      <div className="card">
        <p className="disclaimer" style={{ margin: 0 }}>
          Fasolati is an educational wellness tool, not a medical device. It does not diagnose, treat,
          or prevent disease.
        </p>
      </div>
    </div>
  );
}
