// Off-device sanity tests for PriorityEngine. Not part of the app target.
// Run: swiftc ThadmanRunSheet/Services/PriorityEngine.swift DevTests/main.swift -o /tmp/enginetest && /tmp/enginetest

import Foundation

var failures = 0

func expect(_ condition: Bool, _ label: String) {
    if condition {
        print("PASS  \(label)")
    } else {
        print("FAIL  \(label)")
        failures += 1
    }
}

let now = Date(timeIntervalSince1970: 1_800_000_000)

func snapshot(
    name: String,
    goalRank: Int? = nil,
    daysStale: Double? = nil,
    parkNote: String? = nil,
    todos: Int = 0
) -> ProjectSnapshot {
    ProjectSnapshot(
        id: UUID(),
        name: name,
        detail: "",
        goalText: goalRank.map { "goal \($0)" },
        goalRank: goalRank,
        lastActivityAt: daysStale.map { now.addingTimeInterval(-$0 * 86_400) },
        openTodoCount: todos,
        latestParkNote: parkNote
    )
}

// 1. Goals dominate: goal #1 beats goal #2 regardless of staleness.
do {
    let top = snapshot(name: "top-goal", goalRank: 1, daysStale: 0)
    let second = snapshot(name: "second-goal", goalRank: 2, daysStale: 300, parkNote: "note")
    let ranked = PriorityEngine.rank([second, top], now: now)
    expect(ranked.first?.id == top.id, "goal #1 outranks goal #2 even when #2 is very stale with a note")
}

// 2. Any goal beats no goal.
do {
    let withGoal = snapshot(name: "with-goal", goalRank: 5)
    let without = snapshot(name: "no-goal", daysStale: 400, parkNote: "note", todos: 9)
    let ranked = PriorityEngine.rank([without, withGoal], now: now)
    expect(ranked.first?.id == withGoal.id, "goal-linked build outranks goal-less build")
}

// 3. Staleness breaks ties within the same goal tier.
do {
    let fresh = snapshot(name: "fresh", goalRank: 1, daysStale: 0)
    let stale = snapshot(name: "stale", goalRank: 1, daysStale: 14)
    let ranked = PriorityEngine.rank([fresh, stale], now: now)
    expect(ranked.first?.id == stale.id, "staler build wins within the same goal tier")
}

// 4. A parked note boosts within a tier.
do {
    let plain = snapshot(name: "plain", goalRank: 2, daysStale: 3)
    let parked = snapshot(name: "parked", goalRank: 2, daysStale: 3, parkNote: "stopped at auth flow")
    let ranked = PriorityEngine.rank([plain, parked], now: now)
    expect(ranked.first?.id == parked.id, "parked note wins within the same goal tier and staleness")
}

// 5. Reasons mention the goal and the stale streak.
do {
    let p = snapshot(name: "p", goalRank: 1, daysStale: 21, parkNote: "note", todos: 2)
    let scored = PriorityEngine.score(p, now: now)
    expect(scored.reason.contains("goal #1"), "reason mentions the goal")
    expect(scored.reason.contains("untouched for 21 days"), "reason mentions staleness")
    expect(scored.reason.contains("2 open todos"), "reason mentions open todos")
}

// 6. Deterministic ordering for identical scores.
do {
    let a = snapshot(name: "a")
    let b = snapshot(name: "b")
    let first = PriorityEngine.rank([a, b], now: now).map(\.id)
    let second = PriorityEngine.rank([b, a], now: now).map(\.id)
    expect(first == second, "identical inputs rank deterministically regardless of input order")
}

// 7. Goal floor: very low-priority goals still score at least 10.
do {
    let lowGoal = snapshot(name: "low", goalRank: 20)
    let scored = PriorityEngine.score(lowGoal, now: now)
    expect(scored.score >= 10, "deep goal ranks floor at 10 points")
}

if failures == 0 {
    print("\nAll engine tests passed.")
    exit(0)
} else {
    print("\n\(failures) test(s) failed.")
    exit(1)
}
