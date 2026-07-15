# Fasolati Web Dashboard

The browser companion to the Fasolati iOS app: your mouth as a window to your
whole-body health. Same tri-sensory check-in (look / smell / feel), same
narrative "story" reports, same systemic radar — running client-side in any
modern browser.

> Educational wellness tool, **not a medical device**. Non-diagnostic by design.

## Why this exists

Choice 19c was cross-platform "both together." Rather than reimplement the
science, the web app **shares the exact reasoning** of the iOS app: the
`ScienceEngine` is ported one-to-one to TypeScript
(`src/lib/scienceEngine.ts`) from the Swift version
(`Fasolati/Fasolati/Services/ScienceEngine.swift`), including the same
oral-signal -> body-system knowledge base, weights, rationales, and citations.
Keeping them in lockstep means iOS and web always tell the same story.

## Features

- **Tri-sensory check-in** — look / smell / feel scales plus an optional
  per-signal detail pass.
- **Narrative report** — a warm "chapter" comparing today to your last check-in.
- **Systemic radar** — an SVG version of the iOS Canvas radar.
- **Cited system detail** — each systemic claim expands to a rationale and a
  literature citation.
- **Adaptive care plan** and **one-click handoff** (Web Share API, falling back
  to clipboard).
- **Privacy-first** — check-ins live in `localStorage`; nothing is uploaded
  unless you add an AI key (then only the summary text goes to your chosen API)
  or share a report yourself.

## Hybrid AI

`src/lib/aiAssessment.ts` mirrors the iOS logic: the science engine always
produces grounded system scores and can write the narrative itself. With an
OpenAI-compatible key (Settings), an LLM writes a richer narrative on top of the
same grounded facts, instructed not to invent associations. Fully usable
offline.

## Develop

```bash
cd fasolati-web
npm install
npm run dev        # http://localhost:5173
```

## Verify

```bash
npm run typecheck  # tsc --noEmit
npm run test       # vitest — science engine parity tests
npm run build      # tsc -b && vite build
```

CI runs all three on every push (`.github/workflows/fasolati-web.yml`).

## Layout

```
fasolati-web/
├── index.html
├── src/
│   ├── lib/
│   │   ├── scienceEngine.ts        # shared moat (ported from Swift)
│   │   ├── scienceEngine.test.ts   # parity tests
│   │   ├── aiAssessment.ts         # hybrid narrative + care plan
│   │   ├── storage.ts              # localStorage persistence
│   │   └── types.ts
│   ├── components/
│   │   ├── CheckInFlow.tsx
│   │   ├── Report.tsx
│   │   ├── SystemRadar.tsx
│   │   └── Settings.tsx
│   ├── App.tsx
│   ├── main.tsx
│   └── styles.css
└── vite.config.ts
```

## Deploy

`npm run build` emits a static `dist/` (relative `base`), deployable to GitHub
Pages, Netlify, Vercel, or served under a path on the existing gengyve.com site.

## Next

- Shared opt-in sync API so the same account's check-ins appear on iOS and web
- Wearable correlation (idea #6) once a sync backend exists
- Keep `scienceEngine.ts` and `ScienceEngine.swift` in sync as the knowledge
  base grows (a future codegen step could generate both from one source)
```
