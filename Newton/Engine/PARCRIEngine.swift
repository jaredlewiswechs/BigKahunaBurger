import Foundation
import SwiftUI

// MARK: - PARCRI Engine
// The five invariants: Diffs only. Intent first. Compress to learn.
// Boundary on recursion. Reversible state.
// This is not an app framework. This is an operating system for thought.

@Observable
final class PARCRIEngine {

    // MARK: - State

    /// The single-file state — every diff ever applied, in order
    private(set) var timeline: [StateDiff] = []

    /// Current cursor position in the timeline (for undo/redo)
    private(set) var cursor: Int = -1

    /// Active intents — goals the system is executing toward
    private(set) var intents: [Intent] = []

    /// Compression ledger — tracks what the system has learned
    private(set) var compressions: [Compression] = []

    /// Recursion boundaries — prevents infinite loops
    private let maxRecursionDepth: Int = 26  // The 26 patterns

    // MARK: - Invariant 1: Diffs Only

    /// Never store the whole state, just the changes.
    /// Version control at the computation layer.
    func apply(_ diff: StateDiff) {
        // Trim any future diffs if we're not at the end (branching)
        if cursor < timeline.count - 1 {
            timeline = Array(timeline.prefix(cursor + 1))
        }
        timeline.append(diff)
        cursor = timeline.count - 1
    }

    /// Reconstruct current state by replaying diffs up to cursor
    func currentState() -> NewtonState {
        var state = NewtonState()
        for i in 0...max(0, cursor) where i < timeline.count {
            state.apply(timeline[i])
        }
        return state
    }

    // MARK: - Invariant 2: Intent First

    /// The system doesn't execute actions, it executes goals.
    func declareIntent(_ intent: Intent) {
        intents.append(intent)
        apply(.intentDeclared(intent))
    }

    func resolveIntent(_ id: UUID) {
        if let index = intents.firstIndex(where: { $0.id == id }) {
            let intent = intents.remove(at: index)
            apply(.intentResolved(intent))
        }
    }

    // MARK: - Invariant 3: Compress to Learn

    /// The system gets smaller as it gets smarter.
    /// When patterns repeat, compress them into a single rule.
    func compress() {
        let state = currentState()

        // Find cards that have been answered correctly 3+ times in a row
        // and compress their review interval
        for card in state.cards where card.streak >= 3 {
            let compression = Compression(
                cardID: card.id,
                previousInterval: card.reviewInterval,
                newInterval: card.reviewInterval * 2,
                reason: "Mastery detected: \(card.streak) consecutive correct"
            )
            compressions.append(compression)
            apply(.compressed(compression))
        }
    }

    // MARK: - Invariant 4: Boundary on Recursion

    /// It can't spiral, it has to close.
    /// Every cognitive loop must converge.
    func executeLoop(_ loop: CognitiveLoop) -> CognitiveLoop.Result {
        var current = loop
        var depth = 0

        while !current.hasConverged && depth < maxRecursionDepth {
            current = current.step()
            depth += 1
        }

        let result = CognitiveLoop.Result(
            converged: current.hasConverged,
            steps: depth,
            value: current.currentValue,
            distance: current.distance
        )

        apply(.loopCompleted(result))
        return result
    }

    // MARK: - Invariant 5: Reversible State

    /// You can undo anything. Go back to any point.
    func undo() {
        if cursor > 0 {
            cursor -= 1
        }
    }

    func redo() {
        if cursor < timeline.count - 1 {
            cursor += 1
        }
    }

    func rewindTo(_ index: Int) {
        guard index >= 0, index < timeline.count else { return }
        cursor = index
    }

    // MARK: - Persistence

    /// Save the entire timeline to a single file
    func save() throws -> Data {
        let snapshot = EngineSnapshot(
            timeline: timeline,
            cursor: cursor,
            intents: intents,
            compressions: compressions
        )
        return try JSONEncoder().encode(snapshot)
    }

    /// Restore from a single file
    func restore(from data: Data) throws {
        let snapshot = try JSONDecoder().decode(EngineSnapshot.self, from: data)
        timeline = snapshot.timeline
        cursor = snapshot.cursor
        intents = snapshot.intents
        compressions = snapshot.compressions
    }
}

// MARK: - Intent

struct Intent: Codable, Identifiable {
    let id: UUID
    let goal: String
    let created: Date
    var status: Status

    enum Status: String, Codable {
        case active
        case resolved
        case abandoned
    }

    init(goal: String) {
        self.id = UUID()
        self.goal = goal
        self.created = Date()
        self.status = .active
    }
}

// MARK: - Compression

struct Compression: Codable, Identifiable {
    let id: UUID
    let cardID: UUID
    let previousInterval: TimeInterval
    let newInterval: TimeInterval
    let reason: String
    let timestamp: Date

    init(cardID: UUID, previousInterval: TimeInterval, newInterval: TimeInterval, reason: String) {
        self.id = UUID()
        self.cardID = cardID
        self.previousInterval = previousInterval
        self.newInterval = newInterval
        self.reason = reason
        self.timestamp = Date()
    }
}

// MARK: - Engine Snapshot (Single File)

struct EngineSnapshot: Codable {
    let timeline: [StateDiff]
    let cursor: Int
    let intents: [Intent]
    let compressions: [Compression]
}
