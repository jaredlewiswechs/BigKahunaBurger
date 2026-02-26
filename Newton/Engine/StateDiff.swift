import Foundation

// MARK: - StateDiff
// Invariant 1: Diffs Only
// Never store the whole state, just the changes.
// This is version control at the computation layer.

enum StateDiff: Codable {
    // Card operations
    case cardAdded(Card)
    case cardUpdated(id: UUID, front: String, back: String)
    case cardRemoved(id: UUID)
    case cardReviewed(id: UUID, correct: Bool, timestamp: Date)

    // Lesson operations
    case lessonUnlocked(id: String)
    case lessonCompleted(id: String, score: Double)

    // TinyTalk operations
    case scriptSaved(id: UUID, name: String, source: String)
    case scriptDeleted(id: UUID)
    case scriptExecuted(id: UUID, output: String)

    // Note operations
    case noteAdded(id: UUID, content: String)
    case noteUpdated(id: UUID, content: String)
    case noteDeleted(id: UUID)

    // Intent operations
    case intentDeclared(Intent)
    case intentResolved(Intent)

    // Compression operations
    case compressed(Compression)

    // Cognitive loop operations
    case loopCompleted(CognitiveLoop.Result)

    // Calculator operations
    case calculationPerformed(expression: String, result: String, steps: Int)
}
