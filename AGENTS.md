# AGENTS.md

## Cursor Cloud specific instructions

### What this repo is
- A single-page static white paper website: `index.html` plus `ui-enhancements.css`, deployed to GitHub Pages (`CNAME` -> `epoch4-energy.com`). There is **no build step** — the served files are the source files.
- Third-party JS (GSAP, html2pdf) is loaded from CDNs at runtime, so previewing requires network access to those CDNs.
- An optional Python script `generate_animations.py` generates MP4 loops for the figures via the paid Replicate API. It is normally run by the weekly GitHub Action `.github/workflows/generate-animations.yml`, not during local dev. See `README.md` for its usage/env vars.

### Running / previewing the site (dev)
- Serve from the repo root with `python3 -m http.server 8000`, then open `http://localhost:8000/index.html`. Opening `index.html` via `file://` also mostly works but a local server is closer to the deployed GitHub Pages behavior.

### Lint / test / build
- There are **no automated tests, linters, or build tooling** configured for this repo. "Building" the site is a no-op; verification is done by loading the page in a browser.

### Animation script
- `generate_animations.py` requires `REPLICATE_API_TOKEN` and makes **paid** API calls; without the token it exits cleanly with an error message (`exit code 1`). Do not run it end-to-end unless intentionally generating animations (it costs money and writes MP4s into `animations/`).

### Gotchas
- Content sections use a `.reveal` class (CSS `opacity: 0`) that is added and then un-hidden by the main inline `<script>` at the bottom of `index.html`. If that script fails to run, the class is never added, so content still renders fully — but interactive JS features (in-browser "Download as PDF", scroll/reveal animations, back-to-top toggle) depend on that script executing successfully.
- Anchor-based navigation (top nav / table-of-contents links) is native HTML and works independently of the inline script.
