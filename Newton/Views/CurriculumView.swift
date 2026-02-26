import SwiftUI

// MARK: - Curriculum View
// Seven courses. Real data. Real skills.
// The student's entire learning environment.

struct CurriculumView: View {
    @Bindable var engine: PARCRIEngine

    private var state: NewtonState { engine.currentState() }

    var body: some View {
        NavigationStack {
            List {
                // Overall progress
                Section {
                    let completed = state.lessons.filter { $0.isCompleted }.count
                    let total = state.lessons.count

                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Overall Progress")
                                .font(.headline)
                            Spacer()
                            Text("\(completed)/\(total)")
                                .font(.caption.monospaced())
                                .foregroundStyle(.secondary)
                        }
                        ProgressView(value: Double(completed), total: Double(total))
                            .tint(.orange)
                    }
                    .padding(.vertical, 4)
                }

                // Courses
                ForEach(Array(Curriculum.courses.enumerated()), id: \.offset) { courseIndex, course in
                    Section {
                        let courseLessons = state.lessons.filter { $0.courseIndex == courseIndex }

                        ForEach(courseLessons) { lesson in
                            NavigationLink {
                                LessonDetailView(engine: engine, lesson: lesson)
                            } label: {
                                HStack(spacing: 12) {
                                    // Status icon
                                    Image(systemName: statusIcon(for: lesson))
                                        .font(.title3)
                                        .foregroundStyle(statusColor(for: lesson))
                                        .frame(width: 28)

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(lesson.title)
                                            .font(.body.weight(.medium))
                                        Text(lesson.description)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                            .lineLimit(1)
                                    }

                                    Spacer()

                                    if let score = lesson.score {
                                        Text("\(Int(score))%")
                                            .font(.caption.monospaced())
                                            .foregroundStyle(score >= 80 ? .green : .orange)
                                    }

                                    if !lesson.isUnlocked {
                                        Image(systemName: "lock.fill")
                                            .font(.caption)
                                            .foregroundStyle(.tertiary)
                                    }
                                }
                                .padding(.vertical, 2)
                            }
                            .disabled(!lesson.isUnlocked)
                        }
                    } header: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Course \(courseIndex + 1): \(course.title)")
                                .font(.caption.bold())
                            Text(course.description)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .navigationTitle("Curriculum")
        }
    }

    private func statusIcon(for lesson: Lesson) -> String {
        if lesson.isCompleted { return "checkmark.circle.fill" }
        if lesson.isUnlocked { return "circle" }
        return "lock.circle"
    }

    private func statusColor(for lesson: Lesson) -> Color {
        if lesson.isCompleted { return .green }
        if lesson.isUnlocked { return .orange }
        return .gray
    }
}

// MARK: - Lesson Detail View

struct LessonDetailView: View {
    @Bindable var engine: PARCRIEngine
    let lesson: Lesson

    @State private var currentExerciseIndex = 0
    @State private var answers: [UUID: String] = [:]
    @State private var showingResults = false
    @State private var lessonScore: Double = 0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Lesson header
                VStack(alignment: .leading, spacing: 8) {
                    Text(lesson.displayNumber)
                        .font(.caption.monospaced())
                        .foregroundStyle(.orange)
                    Text(lesson.title)
                        .font(.largeTitle.bold())
                    Text(lesson.description)
                        .font(.body)
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal)

                // Concepts
                Section {
                    FlowLayout(spacing: 8) {
                        ForEach(lesson.concepts, id: \.self) { concept in
                            Text(concept)
                                .font(.caption)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(.orange.opacity(0.1))
                                .foregroundStyle(.orange)
                                .clipShape(Capsule())
                        }
                    }
                    .padding(.horizontal)
                } header: {
                    Text("Concepts")
                        .font(.headline)
                        .padding(.horizontal)
                }

                Divider()

                if lesson.isCompleted && !showingResults {
                    // Already completed
                    VStack(spacing: 16) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 48))
                            .foregroundStyle(.green)
                        Text("Lesson Complete")
                            .font(.title2.bold())
                        if let score = lesson.score {
                            Text("Score: \(Int(score))%")
                                .font(.title3)
                                .foregroundStyle(.secondary)
                        }
                        Button("Review Again") {
                            currentExerciseIndex = 0
                            showingResults = false
                            answers = [:]
                        }
                        .buttonStyle(.bordered)
                        .tint(.orange)
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                } else if showingResults {
                    // Results
                    VStack(spacing: 16) {
                        Image(systemName: lessonScore >= 80 ? "star.fill" : "arrow.counterclockwise")
                            .font(.system(size: 48))
                            .foregroundStyle(lessonScore >= 80 ? .yellow : .orange)
                        Text(lessonScore >= 80 ? "Well Done!" : "Keep Practicing")
                            .font(.title2.bold())
                        Text("Score: \(Int(lessonScore))%")
                            .font(.title3)
                        Button("Done") {
                            engine.apply(.lessonCompleted(id: lesson.id, score: lessonScore))
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.orange)
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                } else {
                    // Exercises
                    if currentExerciseIndex < lesson.exercises.count {
                        let exercise = lesson.exercises[currentExerciseIndex]

                        VStack(alignment: .leading, spacing: 16) {
                            Text("Exercise \(currentExerciseIndex + 1) of \(lesson.exercises.count)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .padding(.horizontal)

                            ProgressView(
                                value: Double(currentExerciseIndex),
                                total: Double(lesson.exercises.count)
                            )
                            .tint(.orange)
                            .padding(.horizontal)

                            Text(exercise.prompt)
                                .font(.body.weight(.medium))
                                .padding(.horizontal)

                            HStack {
                                Image(systemName: "lightbulb")
                                    .foregroundStyle(.orange)
                                Text(exercise.hint)
                                    .font(.caption.italic())
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.horizontal)

                            TextEditor(text: Binding(
                                get: { answers[exercise.id] ?? "" },
                                set: { answers[exercise.id] = $0 }
                            ))
                            .font(.system(.body, design: .monospaced))
                            .scrollContentBackground(.hidden)
                            .frame(minHeight: 100)
                            .padding(8)
                            .background(Color(.systemGray6))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                            .padding(.horizontal)

                            HStack {
                                if currentExerciseIndex > 0 {
                                    Button("Previous") {
                                        currentExerciseIndex -= 1
                                    }
                                    .buttonStyle(.bordered)
                                }

                                Spacer()

                                if currentExerciseIndex < lesson.exercises.count - 1 {
                                    Button("Next") {
                                        currentExerciseIndex += 1
                                    }
                                    .buttonStyle(.borderedProminent)
                                    .tint(.orange)
                                } else {
                                    Button("Submit") {
                                        submitLesson()
                                    }
                                    .buttonStyle(.borderedProminent)
                                    .tint(.green)
                                }
                            }
                            .padding(.horizontal)
                        }
                    }
                }
            }
            .padding(.vertical)
        }
        .navigationBarTitleDisplayMode(.inline)
    }

    private func submitLesson() {
        // Simple scoring: did they answer each exercise?
        let answered = lesson.exercises.filter { exercise in
            let answer = answers[exercise.id] ?? ""
            return !answer.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
        lessonScore = Double(answered.count) / Double(lesson.exercises.count) * 100
        showingResults = true
    }
}

// MARK: - Flow Layout

struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = arrange(proposal: proposal, subviews: subviews)
        return result.size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = arrange(proposal: proposal, subviews: subviews)
        for (index, position) in result.positions.enumerated() {
            subviews[index].place(
                at: CGPoint(x: bounds.minX + position.x, y: bounds.minY + position.y),
                proposal: .unspecified
            )
        }
    }

    private func arrange(proposal: ProposedViewSize, subviews: Subviews) -> (size: CGSize, positions: [CGPoint]) {
        let maxWidth = proposal.width ?? .infinity
        var positions: [CGPoint] = []
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > maxWidth, x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            positions.append(CGPoint(x: x, y: y))
            rowHeight = max(rowHeight, size.height)
            x += size.width + spacing
        }

        return (CGSize(width: maxWidth, height: y + rowHeight), positions)
    }
}
