import Foundation

// MARK: - Card
// A flashcard in the Newton system.
// Every review is a diff. Every change is reversible.
// The card compresses as the student learns — longer intervals, fewer reviews.

struct Card: Codable, Identifiable {
    let id: UUID
    var front: String
    var back: String
    var tags: [String]

    // Spaced repetition state
    var reviewCount: Int
    var streak: Int
    var reviewInterval: TimeInterval  // seconds between reviews
    var lastReviewed: Date?
    var nextReview: Date?

    // Learning metrics
    var correctCount: Int
    var incorrectCount: Int

    var accuracy: Double {
        guard reviewCount > 0 else { return 0 }
        return Double(correctCount) / Double(reviewCount)
    }

    var isDue: Bool {
        guard let next = nextReview else { return true }
        return Date() >= next
    }

    init(front: String, back: String, tags: [String] = []) {
        self.id = UUID()
        self.front = front
        self.back = back
        self.tags = tags
        self.reviewCount = 0
        self.streak = 0
        self.reviewInterval = 60 * 60  // 1 hour initial interval
        self.lastReviewed = nil
        self.nextReview = nil
        self.correctCount = 0
        self.incorrectCount = 0
    }

    // MARK: - Review (Invariant 3: Compress to Learn)

    mutating func recordReview(correct: Bool) {
        reviewCount += 1
        lastReviewed = Date()

        if correct {
            correctCount += 1
            streak += 1
            // Compress: the system gets smaller as it gets smarter
            // Each correct answer doubles the interval
            reviewInterval = min(reviewInterval * 2, 60 * 60 * 24 * 30)  // cap at 30 days
        } else {
            incorrectCount += 1
            streak = 0
            // Reset interval on incorrect
            reviewInterval = 60 * 60  // back to 1 hour
        }

        nextReview = Date().addingTimeInterval(reviewInterval)
    }
}
