// Off-device sanity tests for ScienceEngine. Not part of the app target.
// Run: swiftc Fasolati/Services/ScienceEngine.swift DevTests/main.swift -o /tmp/scitest && /tmp/scitest

import Foundation

var failures = 0
func expect(_ condition: Bool, _ label: String) {
    if condition { print("PASS  \(label)") }
    else { print("FAIL  \(label)"); failures += 1 }
}

let engine = ScienceEngine.default

// 1. No signals -> everything calm.
do {
    let result = engine.assess([])
    expect(result.allSatisfy { $0.score == 0 }, "no signals produces all-zero system scores")
    expect(result.count == BodySystem.allCases.count, "every body system is represented")
}

// 2. Bleeding gums light up cardiovascular strongly.
do {
    let result = engine.assess([SignalReading(signal: .gumBleeding, severity: 1.0)])
    let cardio = result.first { $0.system == .cardiovascular }!
    expect(cardio.score > 0, "gum bleeding raises cardiovascular score")
    expect(!cardio.rationales.isEmpty, "cardiovascular assessment includes a rationale")
    expect(!cardio.citations.isEmpty, "cardiovascular assessment includes a citation")
}

// 3. Severity scales the score.
do {
    let low = engine.assess([SignalReading(signal: .gumBleeding, severity: 0.3)]).first { $0.system == .cardiovascular }!
    let high = engine.assess([SignalReading(signal: .gumBleeding, severity: 1.0)]).first { $0.system == .cardiovascular }!
    expect(high.score > low.score, "higher severity yields higher system score")
}

// 4. Scores stay within 0...1.
do {
    let all = OralSignal.allCases.map { SignalReading(signal: $0, severity: 1.0) }
    let result = engine.assess(all)
    expect(result.allSatisfy { $0.score >= 0 && $0.score <= 1 }, "all scores normalized within 0...1")
}

// 5. Results sorted by score descending.
do {
    let result = engine.assess([
        SignalReading(signal: .gumRecession, severity: 1.0),   // cognitive-heavy
        SignalReading(signal: .gumBleeding, severity: 0.2),
    ])
    let scores = result.map(\.score)
    expect(scores == scores.sorted(by: >), "assessments are sorted by score descending")
}

// 6. Bands map correctly.
do {
    let calm = SystemAssessment(system: .cardiovascular, score: 0.1, rationales: [], citations: [])
    let watch = SystemAssessment(system: .cardiovascular, score: 0.4, rationales: [], citations: [])
    let attn = SystemAssessment(system: .cardiovascular, score: 0.8, rationales: [], citations: [])
    expect(calm.band == .calm && watch.band == .watch && attn.band == .attention, "score bands classify correctly")
}

// 7. Low-severity signals don't attach rationales (avoids over-claiming).
do {
    let result = engine.assess([SignalReading(signal: .gumBleeding, severity: 0.1)]).first { $0.system == .cardiovascular }!
    expect(result.rationales.isEmpty, "very mild signals contribute score but not strong rationale claims")
}

// 8. Sense mapping covers the tri-sensory model.
do {
    expect(OralSignal.halitosisVSC.sense == .smell, "breath maps to smell")
    expect(OralSignal.dryMouth.sense == .feel, "dry mouth maps to feel")
    expect(OralSignal.gumRedness.sense == .look, "gum redness maps to look")
}

if failures == 0 {
    print("\nAll science-engine tests passed.")
    exit(0)
} else {
    print("\n\(failures) test(s) failed.")
    exit(1)
}
