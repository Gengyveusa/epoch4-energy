import type { CheckIn } from "./types";

// Privacy-first, on-device parallel to the iOS app: everything lives in the
// browser's localStorage. Nothing is sent anywhere unless the user configures
// an AI key (then only the summary text goes to their chosen API).

const CHECKINS_KEY = "fasolati.checkins";
const API_KEY_KEY = "fasolati.apiKey";
const MODEL_KEY = "fasolati.model";

export function loadCheckIns(): CheckIn[] {
  try {
    const raw = localStorage.getItem(CHECKINS_KEY);
    if (!raw) return [];
    const parsed = JSON.parse(raw) as CheckIn[];
    return parsed.sort((a, b) => b.createdAt.localeCompare(a.createdAt));
  } catch {
    return [];
  }
}

export function saveCheckIns(checkIns: CheckIn[]): void {
  localStorage.setItem(CHECKINS_KEY, JSON.stringify(checkIns));
}

export function getApiKey(): string | null {
  return localStorage.getItem(API_KEY_KEY);
}

export function setApiKey(value: string): void {
  if (value) localStorage.setItem(API_KEY_KEY, value);
  else localStorage.removeItem(API_KEY_KEY);
}

export function getModel(): string {
  return localStorage.getItem(MODEL_KEY) || "gpt-4o-mini";
}

export function setModel(value: string): void {
  localStorage.setItem(MODEL_KEY, value || "gpt-4o-mini");
}

export function uid(): string {
  return (
    globalThis.crypto?.randomUUID?.() ??
    `${Date.now()}-${Math.random().toString(36).slice(2)}`
  );
}
