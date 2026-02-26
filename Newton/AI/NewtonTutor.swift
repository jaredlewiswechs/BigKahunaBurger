import Foundation
import FoundationModels

// MARK: - Newton Tutor
// The on-device AI tutor. Not a chatbot. A SYSTEM.
// It knows where you are in the curriculum. It knows what you got wrong.
// It adapts. It runs inside the architecture.

@available(iOS 26.0, *)
@Observable
final class NewtonTutor {

    private var session: LanguageModelSession

    private(set) var isThinking = false
    private(set) var lastResponse: String?

    private static let systemInstructions = """
        You are Newton, a personal cognitive tutor that lives on the student's device.
        You are private, offline, and belong entirely to the student.

        Your principles (PARCRI):
        1. Diffs only — reference what changed, not everything
        2. Intent first — understand what the student is trying to learn
        3. Compress to learn — give shorter, denser explanations as mastery grows
        4. Boundary on recursion — never spiral; always converge to an answer
        5. Reversible state — the student can always go back

        You specialize in data literacy, computation, and programming concepts.
        Keep responses concise and focused. You are a tutor, not a lecturer.
        Adapt your language to the student's demonstrated level.
        When explaining math, show the convergence — how the answer emerges step by step.
        """

    init() {
        self.session = LanguageModelSession(instructions: Self.systemInstructions)
    }

    // MARK: - Plain Text Response

    func ask(_ prompt: String) async throws -> String {
        isThinking = true
        defer { isThinking = false }

        let response = try await session.respond(to: prompt)
        lastResponse = response.content
        return response.content
    }

    // MARK: - Structured Responses

    func generateHint(for card: Card) async throws -> StudyHint {
        isThinking = true
        defer { isThinking = false }

        let prompt = """
            The student is reviewing a flashcard.
            Front: \(card.front)
            Back: \(card.back)
            They have reviewed it \(card.reviewCount) times with a streak of \(card.streak).
            Generate a helpful hint that guides them toward the answer without giving it away.
            If their streak is high, make the hint more abstract (compress to learn).
            """

        let response = try await session.respond(to: prompt, generating: StudyHint.self)
        return response
    }

    func evaluateAnswer(card: Card, studentAnswer: String) async throws -> AnswerEvaluation {
        isThinking = true
        defer { isThinking = false }

        let prompt = """
            Evaluate the student's answer to this flashcard.
            Question: \(card.front)
            Correct answer: \(card.back)
            Student's answer: \(studentAnswer)
            Be encouraging but honest. If partially correct, explain what's missing.
            """

        let response = try await session.respond(to: prompt, generating: AnswerEvaluation.self)
        return response
    }

    func explainConcept(_ concept: String, level: Int) async throws -> ConceptExplanation {
        isThinking = true
        defer { isThinking = false }

        let depth = level <= 1 ? "beginner" : level <= 3 ? "intermediate" : "advanced"
        let prompt = """
            Explain this concept at a \(depth) level: \(concept)
            Compress to learn: if the student is advanced, be more concise and abstract.
            Always ground the explanation in something concrete.
            """

        let response = try await session.respond(to: prompt, generating: ConceptExplanation.self)
        return response
    }

    func interpretTinyTalk(_ code: String) async throws -> TinyTalkHelp {
        isThinking = true
        defer { isThinking = false }

        let prompt = """
            The student wrote this TinyTalk code:
            ```
            \(code)
            ```
            Help them understand what it does. If there are errors, explain them gently.
            Show the equivalent Python and SQL if applicable.
            TinyTalk is a learning language that bridges to Python, SQL, and pandas.
            """

        let response = try await session.respond(to: prompt, generating: TinyTalkHelp.self)
        return response
    }

    /// Reset session context for a fresh conversation
    func reset() {
        self.session = LanguageModelSession(instructions: Self.systemInstructions)
        lastResponse = nil
    }
}

// MARK: - Availability Wrapper

@Observable
final class TutorAvailability {
    var isAvailable = false
    var unavailableReason: String?

    func check() {
        if #available(iOS 26.0, *) {
            let model = SystemLanguageModel.default
            switch model.availability {
            case .available:
                isAvailable = true
                unavailableReason = nil
            case .unavailable:
                isAvailable = false
                unavailableReason = "Apple Intelligence is not available on this device."
            @unknown default:
                isAvailable = false
                unavailableReason = "Unable to determine model availability."
            }
        } else {
            isAvailable = false
            unavailableReason = "Requires iOS 26 or later."
        }
    }
}
