import Foundation

// MARK: - Newton State
// The entire state of your learning life.
// Reconstructed from diffs. Never stored whole. Always reversible.
// One file. One student. One cognitive computer.

struct NewtonState: Codable {
    var cards: [Card] = []
    var lessons: [Lesson] = Curriculum.buildAllLessons()
    var scripts: [TinyTalkScript] = []
    var notes: [Note] = []
    var calculations: [CalculationRecord] = []

    // MARK: - Apply Diff (Invariant 1)

    mutating func apply(_ diff: StateDiff) {
        switch diff {
        case .cardAdded(let card):
            cards.append(card)

        case .cardUpdated(let id, let front, let back):
            if let i = cards.firstIndex(where: { $0.id == id }) {
                cards[i].front = front
                cards[i].back = back
            }

        case .cardRemoved(let id):
            cards.removeAll { $0.id == id }

        case .cardReviewed(let id, let correct, _):
            if let i = cards.firstIndex(where: { $0.id == id }) {
                cards[i].recordReview(correct: correct)
            }

        case .lessonUnlocked(let id):
            if let i = lessons.firstIndex(where: { $0.id == id }) {
                lessons[i].isUnlocked = true
            }

        case .lessonCompleted(let id, let score):
            if let i = lessons.firstIndex(where: { $0.id == id }) {
                lessons[i].isCompleted = true
                lessons[i].score = score
                // Unlock next lesson
                let nextIndex = i + 1
                if nextIndex < lessons.count {
                    lessons[nextIndex].isUnlocked = true
                }
            }

        case .scriptSaved(let id, let name, let source):
            if let i = scripts.firstIndex(where: { $0.id == id }) {
                scripts[i].name = name
                scripts[i].source = source
                scripts[i].lastModified = Date()
            } else {
                scripts.append(TinyTalkScript(id: id, name: name, source: source))
            }

        case .scriptDeleted(let id):
            scripts.removeAll { $0.id == id }

        case .scriptExecuted(let id, let output):
            if let i = scripts.firstIndex(where: { $0.id == id }) {
                scripts[i].lastOutput = output
                scripts[i].runCount += 1
            }

        case .noteAdded(let id, let content):
            notes.append(Note(id: id, content: content))

        case .noteUpdated(let id, let content):
            if let i = notes.firstIndex(where: { $0.id == id }) {
                notes[i].content = content
                notes[i].lastModified = Date()
            }

        case .noteDeleted(let id):
            notes.removeAll { $0.id == id }

        case .calculationPerformed(let expression, let result, let steps):
            calculations.append(CalculationRecord(
                expression: expression,
                result: result,
                convergenceSteps: steps
            ))

        case .intentDeclared, .intentResolved, .compressed, .loopCompleted:
            break // Handled by the engine directly
        }
    }
}

// MARK: - Supporting Types

struct TinyTalkScript: Codable, Identifiable {
    let id: UUID
    var name: String
    var source: String
    var lastOutput: String?
    var lastModified: Date
    var runCount: Int

    init(id: UUID = UUID(), name: String, source: String) {
        self.id = id
        self.name = name
        self.source = source
        self.lastOutput = nil
        self.lastModified = Date()
        self.runCount = 0
    }
}

struct Note: Codable, Identifiable {
    let id: UUID
    var content: String
    var created: Date
    var lastModified: Date

    init(id: UUID = UUID(), content: String) {
        self.id = id
        self.content = content
        self.created = Date()
        self.lastModified = Date()
    }
}

struct CalculationRecord: Codable, Identifiable {
    let id: UUID
    let expression: String
    let result: String
    let convergenceSteps: Int
    let timestamp: Date

    init(expression: String, result: String, convergenceSteps: Int) {
        self.id = UUID()
        self.expression = expression
        self.result = result
        self.convergenceSteps = convergenceSteps
        self.timestamp = Date()
    }
}
