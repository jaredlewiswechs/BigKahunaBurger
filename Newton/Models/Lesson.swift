import Foundation

// MARK: - Lesson
// A unit in the Newton curriculum.
// Seven courses of data literacy. Real data. Real skills.

struct Lesson: Codable, Identifiable {
    let id: String
    let courseIndex: Int
    let lessonIndex: Int
    let title: String
    let description: String
    let concepts: [String]
    let exercises: [Exercise]
    var isUnlocked: Bool
    var isCompleted: Bool
    var score: Double?

    var displayNumber: String {
        "\(courseIndex + 1).\(lessonIndex + 1)"
    }

    struct Exercise: Codable, Identifiable {
        let id: UUID
        let prompt: String
        let type: ExerciseType
        let solution: String
        let hint: String

        enum ExerciseType: String, Codable {
            case tinyTalk
            case multipleChoice
            case freeResponse
            case calculation
        }
    }
}

// MARK: - Curriculum

struct Curriculum {
    static let courses: [(title: String, description: String, lessons: [(title: String, description: String, concepts: [String])])] = [
        (
            title: "Foundations",
            description: "What is data? How do we observe, record, and reason about the world?",
            lessons: [
                ("Observation", "Learning to see data in everyday life", ["data", "observation", "measurement"]),
                ("Recording", "From observation to structured records", ["records", "fields", "types"]),
                ("Counting", "The first computation: how many?", ["count", "frequency", "aggregation"]),
                ("Comparing", "Finding differences and similarities", ["comparison", "difference", "ratio"]),
                ("Patterns", "Seeing structure in repetition", ["patterns", "sequences", "cycles"]),
            ]
        ),
        (
            title: "Tables",
            description: "Rows, columns, and the shape of structured thought",
            lessons: [
                ("Rows and Columns", "The anatomy of a table", ["rows", "columns", "cells"]),
                ("Filtering", "Seeing only what matters", ["filter", "condition", "subset"]),
                ("Sorting", "Ordering the world", ["sort", "ascending", "descending"]),
                ("Grouping", "Gathering the similar", ["group by", "categories", "buckets"]),
                ("Joining", "Connecting separate truths", ["join", "relationship", "keys"]),
            ]
        ),
        (
            title: "Transformation",
            description: "Changing data from what it is to what you need",
            lessons: [
                ("Select", "Choosing columns of interest", ["select", "projection", "fields"]),
                ("Derive", "Creating new columns from existing ones", ["derive", "compute", "expression"]),
                ("Aggregate", "Summarizing many into one", ["sum", "average", "min", "max"]),
                ("Reshape", "Pivoting perspective", ["pivot", "unpivot", "reshape"]),
                ("Clean", "Handling the imperfect", ["null", "missing", "outlier"]),
            ]
        ),
        (
            title: "TinyTalk",
            description: "Speaking to data in a language designed for learning",
            lessons: [
                ("Hello Data", "Your first TinyTalk program", ["LOAD", "SHOW", "pipeline"]),
                ("Filter & Sort", "Asking questions with code", ["FILTER", "SORT", "WHERE"]),
                ("Group & Count", "Aggregation in TinyTalk", ["GROUP", "COUNT", "BY"]),
                ("Derive & Transform", "Creating new knowledge", ["DERIVE", "AS", "expression"]),
                ("To Python", "Your TinyTalk becomes real code", ["transpile", "Python", "pandas"]),
            ]
        ),
        (
            title: "Analysis",
            description: "Asking questions that matter and finding answers that hold",
            lessons: [
                ("Questions", "Forming good questions from data", ["hypothesis", "question", "inquiry"]),
                ("Distribution", "How values spread", ["distribution", "histogram", "spread"]),
                ("Correlation", "When things move together", ["correlation", "relationship", "scatter"]),
                ("Anomalies", "When something doesn't belong", ["anomaly", "outlier", "detection"]),
                ("Causation", "The hardest question: why?", ["causation", "correlation", "evidence"]),
            ]
        ),
        (
            title: "Systems",
            description: "Data doesn't live alone — it lives in systems",
            lessons: [
                ("Databases", "Where data lives at scale", ["database", "SQL", "storage"]),
                ("APIs", "How systems talk to each other", ["API", "request", "response"]),
                ("Pipelines", "Data in motion", ["pipeline", "ETL", "flow"]),
                ("Privacy", "Data that belongs to people", ["privacy", "consent", "rights"]),
                ("Ethics", "The responsibility of knowing", ["ethics", "bias", "fairness"]),
            ]
        ),
        (
            title: "Convergence",
            description: "Everything you've learned becomes one thing",
            lessons: [
                ("Your Dataset", "Choose data that matters to you", ["personal", "project", "dataset"]),
                ("Your Question", "Ask something only you would ask", ["question", "intent", "purpose"]),
                ("Your Analysis", "Transform, analyze, discover", ["analysis", "pipeline", "insight"]),
                ("Your Story", "Tell what the data told you", ["narrative", "presentation", "story"]),
                ("Your Next Question", "Learning never converges to zero", ["curiosity", "continuation", "growth"]),
            ]
        ),
    ]

    static func buildAllLessons() -> [Lesson] {
        var lessons: [Lesson] = []
        for (ci, course) in courses.enumerated() {
            for (li, lesson) in course.lessons.enumerated() {
                let exercises = lesson.concepts.enumerated().map { (i, concept) in
                    Lesson.Exercise(
                        id: UUID(),
                        prompt: "Explain the concept of '\(concept)' in your own words.",
                        type: i == 0 ? .freeResponse : .tinyTalk,
                        solution: concept,
                        hint: "Think about how \(concept) relates to \(lesson.title.lowercased())."
                    )
                }
                lessons.append(Lesson(
                    id: "\(ci).\(li)",
                    courseIndex: ci,
                    lessonIndex: li,
                    title: lesson.title,
                    description: lesson.description,
                    concepts: lesson.concepts,
                    exercises: exercises,
                    isUnlocked: ci == 0 && li == 0,  // Only first lesson unlocked
                    isCompleted: false
                ))
            }
        }
        return lessons
    }
}
