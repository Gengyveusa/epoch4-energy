# Thadman RunSheet

An iOS run sheet for everything you build. Every project in one ranked list, a
"where you left off" resume card per build, voice-note capture for when you get
sidetracked, and AI-assisted prioritization driven by your stated goals.

## What it does

- **Ranked home list** — open the app and see what to work on next. Ranking is
  driven by your stated goals (Settings → Goals), with staleness as a
  tiebreaker and a small boost for builds that have a parked note (easiest to
  resume).
- **Resume cards** — each build shows the last commit + branch (GitHub builds),
  your latest parked note, and open TODOs in one place.
- **Park It** — getting sidetracked? Swipe a build (or tap Park in its detail
  screen), hit the mic, and say where you left off. Speech is transcribed
  on-device where supported. You can edit before saving, or just type.
- **GitHub sync** — pull-to-refresh (or Settings → Sync GitHub now) upserts a
  project per repo you own, with latest commit message, default branch, last
  activity, and open issue count.
- **Manual builds** — workshop, hardware, 3D prints: add them with **+**.
- **AI re-rank (optional)** — tap the sparkles button to have an LLM re-rank
  the list against your goals with a one-line "why" per build. Works with any
  OpenAI-compatible chat API. Without a key, or offline, the built-in
  on-device heuristic does the ranking — the app never requires the network.

## Requirements

- Xcode 16 or newer (the project uses file-system-synchronized groups)
- iOS 17.0+ device or simulator

## Run it

1. Open `ThadmanRunSheet.xcodeproj` in Xcode.
2. Select the `ThadmanRunSheet` scheme and your device/simulator.
3. First run on a physical device: set your team under
   *Signing & Capabilities* (automatic signing; bundle id
   `com.thadman.runsheet` — change the prefix to your own if needed).
4. Build and run.

## Configure

- **Goals**: Settings → Goals. Most important first; drag to reorder. Link
  builds to goals from each build's detail screen — this is the main priority
  signal.
- **GitHub**: create a fine-grained personal access token
  (github.com → Settings → Developer settings → Fine-grained tokens) with
  read-only **Contents** and **Metadata** on your repos. Paste it in
  Settings → GitHub. Stored in the iOS Keychain.
- **AI**: paste an API key in Settings → AI re-ranking (default model
  `gpt-4o-mini`, default endpoint `api.openai.com`; any OpenAI-compatible API
  works). Also Keychain-stored.

Voice notes ask for microphone + speech recognition permission on first use.

## Layout

```
ThadmanRunSheet/
├── ThadmanRunSheet.xcodeproj
├── ThadmanRunSheet/            # app sources (synced folder — files added here appear in Xcode)
│   ├── App/                    # entry point, SwiftData container
│   ├── Models/                 # Project, Goal, ParkNote, TodoItem (SwiftData)
│   ├── Services/               # PriorityEngine, LLMReRanker, GitHubService/Sync, SpeechTranscriber, KeychainStore
│   └── Views/                  # RankedListView, ProjectDetailView, ParkSheet, AddProjectView, SettingsView
└── DevTests/                   # off-device sanity tests for the ranking engine (not part of the app target)
```

`PriorityEngine` is deliberately pure Foundation so it can be sanity-checked
without Xcode:

```bash
swiftc ThadmanRunSheet/Services/PriorityEngine.swift DevTests/main.swift -o /tmp/enginetest && /tmp/enginetest
```

## Roadmap

- v1: stale-build notifications, iCloud sync, momentum/deadline signals
- v2: GitLab/Notion/Obsidian connectors, TestFlight
