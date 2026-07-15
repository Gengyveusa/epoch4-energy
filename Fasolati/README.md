# Fasolati

Your mouth is a window to your whole-body health. Fasolati turns a 30-second
tri-sensory check-in — **look, smell, feel** — into a narrative "story" of what
your oral signals may say about your cardiovascular, cognitive, inflammatory,
metabolic, and hormonal health, grounded in oral-vascular-neural-axis research.

> Fasolati is an educational wellness tool, **not a medical device**. It does
> not diagnose, treat, or prevent disease. Anything that concerns you belongs in
> a conversation with your dentist or physician.

## What v1 does

- **Tri-sensory check-in** (idea #1): guided photos, then three quick "how does
  it look / smell / feel" scales, then an optional per-signal detail pass.
- **Narrative report** (idea #2, #8): a warm, second-person "chapter" describing
  what today's check-in suggests, comparing against your last one.
- **Systemic radar** (idea #4): a Canvas visualization of how today's oral
  signals reach into each body system, reusing the schema thinking from
  `oral-schema-viz` / `ovn-nexus`.
- **Grounded, cited detail** (Q24): every systemic claim expands to a plain
  rationale and a literature citation, drawn from the on-device science engine.
- **Adaptive care plan** (idea #9): small experiments targeting today's signals;
  your next check-in is where you see if they helped.
- **Dentist handoff** (idea #7): one-tap share of a clean text summary.
- **On-device by default** (idea #8): check-ins and photos never leave the phone
  unless you share a report yourself. Optional cloud sync is stubbed for later.

## Hybrid AI (the moat)

The `ScienceEngine` is a pure-Swift, offline, rule-based knowledge graph mapping
oral signals to body systems with weights, rationales, and citations. It always
produces the grounded system scores and can write the narrative by itself.

When an OpenAI-compatible API key is set (Settings -> AI narrative), an LLM
writes a richer, more personal narrative **on top of the same grounded facts** —
it is instructed not to invent associations. No key, or offline: the science
engine handles everything. This is choice 9c (hybrid grounding) and 10c
(LLM now, custom model later).

## Requirements

- Xcode 16+ (project uses file-system-synchronized groups)
- iOS 17.0+ device or simulator

## Run it

1. Open `Fasolati.xcodeproj` in Xcode.
2. Select the `Fasolati` scheme and a device/simulator.
3. On a physical device, set your team under Signing & Capabilities (bundle id
   `com.fasolati.app`).
4. Build and run. The camera needs a real device; the simulator falls back to
   the photo library.

## Layout

```
Fasolati/
├── Fasolati.xcodeproj
├── Fasolati/
│   ├── App/           FasolatiApp (SwiftData container)
│   ├── Models/        CheckIn, CarePlanItem
│   ├── Services/      ScienceEngine (moat), AIAssessment, PhotoStore, KeychainStore
│   ├── Views/         TimelineView, CheckInFlowView, ReportView, SystemRadarView, CameraPicker, ShareSheet, SettingsView
│   └── Assets.xcassets
└── DevTests/          science-engine tests runnable with plain swiftc
```

Verify the science engine without Xcode:

```bash
swiftc Fasolati/Services/ScienceEngine.swift DevTests/main.swift -o /tmp/scitest && /tmp/scitest
```

## Staged next (from the 10 next-level ideas)

- #3 salivary/pH strip computer vision (the credible bridge toward clinical)
- #5 "ask your mouth" chat grounded in your own history
- #6 wearable correlation engine (HealthKit HR/HRV/sleep vs. oral trends)
- #10 outcome-confirmation flywheel feeding a future custom vision model
- Web dashboard sharing this science engine + opt-in sync (choice 19c)

## Regulatory posture (choice 3c)

Wellness/education now, with a clear upgrade path toward clinical-grade later
(e.g. via idea #3 objective strip readings and idea #10 outcome data). All v1
copy is hedged and non-diagnostic by design.
