import type { BodySystem, OralSignal, SignalReading } from "./scienceEngine";

export interface StoredSystemScore {
  system: BodySystem;
  score: number;
  topRationale?: string;
}

export interface CarePlanItem {
  id: string;
  text: string;
  targetSignal?: OralSignal;
  done: boolean;
}

export interface CheckIn {
  id: string;
  createdAt: string; // ISO
  lookScore: number;
  smellScore: number;
  feelScore: number;
  readings: SignalReading[];
  narrative: string;
  narrativeIsAI: boolean;
  systemScores: StoredSystemScore[];
  carePlan: CarePlanItem[];
}

export function vitalsIndex(c: Pick<CheckIn, "lookScore" | "smellScore" | "feelScore">): number {
  return (c.lookScore + c.smellScore + c.feelScore) / 3;
}

// Displayed 0..100 where higher = healthier (inverse of attention index).
export function vitalsScore(c: Pick<CheckIn, "lookScore" | "smellScore" | "feelScore">): number {
  return Math.round((1 - vitalsIndex(c)) * 100);
}
