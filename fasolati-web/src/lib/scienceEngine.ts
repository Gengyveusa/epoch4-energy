// TypeScript port of the Fasolati Swift ScienceEngine. Kept in lockstep with
// Fasolati/Fasolati/Services/ScienceEngine.swift so iOS and web reason
// identically. This is the shared "science backbone" the AI narrative sits on.

export type Sense = "look" | "smell" | "feel";

export const ORAL_SIGNALS = [
  "gumRedness",
  "gumBleeding",
  "gumRecession",
  "plaqueBiofilm",
  "tongueCoating",
  "halitosisVSC",
  "dryMouth",
  "toothSensitivity",
  "tasteChange",
  "cankerSores",
] as const;

export type OralSignal = (typeof ORAL_SIGNALS)[number];

export const SIGNAL_LABEL: Record<OralSignal, string> = {
  gumRedness: "Gum redness / inflammation",
  gumBleeding: "Gum bleeding",
  gumRecession: "Gum recession",
  plaqueBiofilm: "Plaque / biofilm buildup",
  tongueCoating: "Tongue coating",
  halitosisVSC: "Breath odor (VSCs)",
  dryMouth: "Dry mouth",
  toothSensitivity: "Tooth sensitivity",
  tasteChange: "Taste changes",
  cankerSores: "Mouth sores",
};

export const SIGNAL_SENSE: Record<OralSignal, Sense> = {
  gumRedness: "look",
  gumBleeding: "look",
  gumRecession: "look",
  plaqueBiofilm: "look",
  tongueCoating: "look",
  cankerSores: "look",
  halitosisVSC: "smell",
  dryMouth: "feel",
  toothSensitivity: "feel",
  tasteChange: "feel",
};

export const BODY_SYSTEMS = [
  "cardiovascular",
  "cognitive",
  "inflammatoryImmune",
  "metabolic",
  "hormonal",
] as const;

export type BodySystem = (typeof BODY_SYSTEMS)[number];

export const SYSTEM_LABEL: Record<BodySystem, string> = {
  cardiovascular: "Cardiovascular",
  cognitive: "Cognitive / Brain",
  inflammatoryImmune: "Inflammatory / Immune",
  metabolic: "Metabolic",
  hormonal: "Hormonal",
};

export interface SignalSystemLink {
  signal: OralSignal;
  system: BodySystem;
  weight: number; // 0..1
  rationale: string;
  citation: string;
}

export interface SignalReading {
  signal: OralSignal;
  severity: number; // 0..1
}

export type Band = "Looking calm" | "Worth watching" | "Worth a closer look";

export interface SystemAssessment {
  system: BodySystem;
  score: number; // 0..1
  rationales: string[];
  citations: string[];
  band: Band;
}

function bandFor(score: number): Band {
  if (score < 0.25) return "Looking calm";
  if (score < 0.55) return "Worth watching";
  return "Worth a closer look";
}

// The bundled knowledge base — identical associations to the Swift engine.
export const DEFAULT_LINKS: SignalSystemLink[] = [
  // Cardiovascular
  { signal: "gumBleeding", system: "cardiovascular", weight: 0.9,
    rationale: "Bleeding gums signal periodontal inflammation, which is repeatedly associated with higher cardiovascular risk as oral bacteria and inflammatory mediators enter the bloodstream.",
    citation: "Sanz M, et al. Periodontitis and cardiovascular diseases. J Clin Periodontol. 2020." },
  { signal: "gumRedness", system: "cardiovascular", weight: 0.7,
    rationale: "Gum inflammation raises systemic inflammatory markers (e.g. CRP) linked to arterial health.",
    citation: "Tonetti MS, et al. Treatment of periodontitis and endothelial function. NEJM. 2007." },
  { signal: "plaqueBiofilm", system: "cardiovascular", weight: 0.5,
    rationale: "Dental biofilm harbors species implicated in atherosclerotic plaque.",
    citation: "Kozarov E, et al. Human atherosclerotic plaque contains oral pathogens. Arterioscler Thromb Vasc Biol. 2005." },

  // Cognitive / brain
  { signal: "gumRecession", system: "cognitive", weight: 0.7,
    rationale: "Advancing periodontitis has been associated with cognitive decline; P. gingivalis and its gingipains have been detected in Alzheimer's brain tissue.",
    citation: "Dominy SS, et al. P. gingivalis in Alzheimer's disease brains. Sci Adv. 2019." },
  { signal: "gumBleeding", system: "cognitive", weight: 0.6,
    rationale: "Chronic oral inflammation is one proposed contributor to neuroinflammatory pathways.",
    citation: "Kamer AR, et al. Periodontal inflammation and Alzheimer's. J Alzheimers Dis. 2008." },
  { signal: "halitosisVSC", system: "cognitive", weight: 0.3,
    rationale: "Volatile sulfur compounds reflect anaerobic bacterial load that can drive systemic inflammatory signaling.",
    citation: "Tonzetich J. Production of VSCs in the oral cavity. J Periodontol. 1977." },

  // Inflammatory / immune
  { signal: "gumRedness", system: "inflammatoryImmune", weight: 0.9,
    rationale: "Redness is the visible edge of a local immune response; sustained, it contributes to systemic inflammatory burden.",
    citation: "Hajishengallis G. Periodontitis: microbial immune subversion to systemic inflammation. Nat Rev Immunol. 2015." },
  { signal: "cankerSores", system: "inflammatoryImmune", weight: 0.6,
    rationale: "Recurrent mouth ulcers can reflect immune dysregulation or nutritional deficiency.",
    citation: "Scully C, Porter S. Recurrent aphthous stomatitis. J Oral Pathol Med. 2008." },
  { signal: "tongueCoating", system: "inflammatoryImmune", weight: 0.4,
    rationale: "A heavy tongue coating reflects microbial and immune activity at a key oral surface.",
    citation: "Seerangaiyan K, et al. Tongue coating and oral malodor. J Breath Res. 2018." },

  // Metabolic
  { signal: "gumBleeding", system: "metabolic", weight: 0.8,
    rationale: "Periodontitis and diabetes are bidirectionally linked; gum inflammation can worsen glycemic control and vice versa.",
    citation: "Preshaw PM, et al. Periodontitis and diabetes: a two-way relationship. Diabetologia. 2012." },
  { signal: "dryMouth", system: "metabolic", weight: 0.6,
    rationale: "Persistent dry mouth can accompany elevated blood glucose and dehydration.",
    citation: "Lopez-Pintor RM, et al. Xerostomia in diabetes. J Diabetes Res. 2016." },
  { signal: "plaqueBiofilm", system: "metabolic", weight: 0.4,
    rationale: "Biofilm dysbiosis interacts with metabolic and inflammatory pathways.",
    citation: "Genco RJ, Borgnakke WS. Risk factors for periodontal disease. Periodontol 2000. 2013." },

  // Hormonal
  { signal: "gumRedness", system: "hormonal", weight: 0.6,
    rationale: "Gum tissue is sensitive to hormonal shifts (puberty, menstrual cycle, pregnancy, menopause), which can amplify inflammation.",
    citation: "Mariotti A. Sex steroid hormones and the periodontium. Ann Periodontol. 1994." },
  { signal: "gumBleeding", system: "hormonal", weight: 0.5,
    rationale: "Pregnancy gingivitis is a well-known hormone-driven increase in gum bleeding.",
    citation: "Figuero E, et al. Pregnancy and periodontal disease. J Clin Periodontol. 2013." },
  { signal: "dryMouth", system: "hormonal", weight: 0.4,
    rationale: "Salivary flow is influenced by hormonal changes, notably around menopause.",
    citation: "Agha-Hosseini F, et al. Menopause and oral dryness. Gerodontology. 2009." },
];

export class ScienceEngine {
  constructor(public links: SignalSystemLink[] = DEFAULT_LINKS) {}

  private maxWeightPerSystem(): Record<BodySystem, number> {
    const totals = Object.fromEntries(BODY_SYSTEMS.map((s) => [s, 0])) as Record<BodySystem, number>;
    for (const link of this.links) totals[link.system] += link.weight;
    return totals;
  }

  assess(readings: SignalReading[]): SystemAssessment[] {
    const severity = new Map<OralSignal, number>();
    for (const r of readings) {
      const v = Math.max(0, Math.min(1, r.severity));
      severity.set(r.signal, Math.max(severity.get(r.signal) ?? 0, v));
    }
    const normalizers = this.maxWeightPerSystem();

    const scored = new Map<BodySystem, { score: number; rationales: string[]; citations: string[] }>();
    for (const link of this.links) {
      const sev = severity.get(link.signal);
      if (!sev || sev <= 0) continue;
      const entry = scored.get(link.system) ?? { score: 0, rationales: [], citations: [] };
      entry.score += link.weight * sev;
      if (sev >= 0.34) {
        entry.rationales.push(link.rationale);
        entry.citations.push(link.citation);
      }
      scored.set(link.system, entry);
    }

    return BODY_SYSTEMS.map((system) => {
      const entry = scored.get(system) ?? { score: 0, rationales: [], citations: [] };
      const denom = normalizers[system] || 1;
      const normalized = denom > 0 ? Math.min(1, entry.score / denom) : 0;
      return {
        system,
        score: normalized,
        rationales: [...new Set(entry.rationales)],
        citations: [...new Set(entry.citations)],
        band: bandFor(normalized),
      };
    }).sort((a, b) => b.score - a.score);
  }
}

export const defaultEngine = new ScienceEngine();
