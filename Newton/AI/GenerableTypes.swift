import Foundation
import FoundationModels

// MARK: - Generable Types
// Structured output types for the on-device AI.
// These use guided generation — constrained decoding at the token level.
// The model is literally forced to produce valid Swift types.

@available(iOS 26.0, *)
@Generable
struct StudyHint {
    @Guide(description: "A concise hint that guides the student toward the answer without revealing it")
    var hint: String

    @Guide(description: "The difficulty level of the hint: easy gives more away, hard is more abstract")
    var difficulty: String

    @Guide(description: "A short encouraging message for the student")
    var encouragement: String
}

@available(iOS 26.0, *)
@Generable
struct AnswerEvaluation {
    @Guide(description: "Whether the student's answer is correct, partially correct, or incorrect")
    var verdict: String

    @Guide(description: "Detailed feedback explaining what's right and what needs work")
    var feedback: String

    @Guide(description: "A score from 0 to 100 representing accuracy")
    var score: Int

    @Guide(description: "The next step the student should take")
    var nextStep: String
}

@available(iOS 26.0, *)
@Generable
struct ConceptExplanation {
    @Guide(description: "A clear, concise explanation of the concept")
    var explanation: String

    @Guide(description: "A concrete real-world example illustrating the concept")
    var example: String

    @Guide(description: "A question to check the student's understanding")
    var checkQuestion: String
}

@available(iOS 26.0, *)
@Generable
struct TinyTalkHelp {
    @Guide(description: "What the TinyTalk code does in plain English")
    var explanation: String

    @Guide(description: "The equivalent Python code")
    var pythonEquivalent: String

    @Guide(description: "The equivalent SQL query, if applicable")
    var sqlEquivalent: String

    @Guide(description: "Any errors or improvements suggested")
    var suggestions: String
}

@available(iOS 26.0, *)
@Generable
struct CurriculumSuggestion {
    @Guide(description: "The recommended next lesson based on student progress")
    var nextLesson: String

    @Guide(description: "Why this lesson is recommended now")
    var reasoning: String

    @Guide(description: "What prerequisite knowledge the student has demonstrated")
    var prerequisites: String
}

@available(iOS 26.0, *)
@Generable
struct CalculatorExplanation {
    @Guide(description: "Step-by-step breakdown of how the computation converges")
    var steps: String

    @Guide(description: "The mathematical concept being demonstrated")
    var concept: String

    @Guide(description: "Why the loop converges in this many steps")
    var convergenceExplanation: String
}
