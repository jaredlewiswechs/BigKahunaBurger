import SwiftUI
import FoundationModels

// MARK: - Study View
// Your cards. Your learning history. All local. All diffs. All reversible.
// The AI tutor runs inside the architecture.
// It knows what you got wrong last week.

struct StudyView: View {
    @Bindable var engine: PARCRIEngine

    @State private var showingAddCard = false
    @State private var selectedCard: Card?
    @State private var showingReview = false
    @State private var newFront = ""
    @State private var newBack = ""
    @State private var newTags = ""

    private var state: NewtonState { engine.currentState() }

    private var dueCards: [Card] {
        state.cards.filter { $0.isDue }
    }

    var body: some View {
        NavigationStack {
            List {
                // Due cards section
                if !dueCards.isEmpty {
                    Section {
                        Button {
                            showingReview = true
                        } label: {
                            HStack {
                                Image(systemName: "brain.head.profile")
                                    .font(.title2)
                                    .foregroundStyle(.orange)
                                VStack(alignment: .leading) {
                                    Text("Review Due Cards")
                                        .font(.headline)
                                    Text("\(dueCards.count) cards ready")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .foregroundStyle(.tertiary)
                            }
                            .padding(.vertical, 4)
                        }
                    } header: {
                        Text("Ready for Review")
                    }
                }

                // Stats
                if !state.cards.isEmpty {
                    Section {
                        LabeledContent("Total Cards", value: "\(state.cards.count)")
                        LabeledContent("Due Now", value: "\(dueCards.count)")
                        LabeledContent("Average Accuracy",
                            value: String(format: "%.0f%%", averageAccuracy * 100))
                        LabeledContent("Total Reviews",
                            value: "\(state.cards.reduce(0) { $0 + $1.reviewCount })")
                    } header: {
                        Text("Progress")
                    }
                }

                // All cards
                Section {
                    if state.cards.isEmpty {
                        ContentUnavailableView(
                            "No Cards Yet",
                            systemImage: "rectangle.stack",
                            description: Text("Add your first flashcard to begin learning.")
                        )
                    } else {
                        ForEach(state.cards) { card in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(card.front)
                                    .font(.body.weight(.medium))
                                HStack {
                                    Text(card.back)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                    Spacer()
                                    if card.streak > 0 {
                                        Text("\(card.streak) streak")
                                            .font(.caption2)
                                            .foregroundStyle(.orange)
                                    }
                                }
                                if !card.tags.isEmpty {
                                    HStack(spacing: 4) {
                                        ForEach(card.tags, id: \.self) { tag in
                                            Text(tag)
                                                .font(.caption2)
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 2)
                                                .background(.ultraThinMaterial)
                                                .clipShape(Capsule())
                                        }
                                    }
                                }
                            }
                            .padding(.vertical, 2)
                        }
                    }
                } header: {
                    Text("All Cards")
                }
            }
            .navigationTitle("Study")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showingAddCard = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingAddCard) {
                addCardSheet
            }
            .fullScreenCover(isPresented: $showingReview) {
                ReviewSessionView(engine: engine, cards: dueCards)
            }
        }
    }

    private var averageAccuracy: Double {
        let reviewed = state.cards.filter { $0.reviewCount > 0 }
        guard !reviewed.isEmpty else { return 0 }
        return reviewed.reduce(0.0) { $0 + $1.accuracy } / Double(reviewed.count)
    }

    private var addCardSheet: some View {
        NavigationStack {
            Form {
                Section("Front") {
                    TextField("Question or prompt", text: $newFront)
                }
                Section("Back") {
                    TextField("Answer", text: $newBack)
                }
                Section("Tags") {
                    TextField("Comma-separated tags", text: $newTags)
                }
            }
            .navigationTitle("New Card")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        resetForm()
                        showingAddCard = false
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        let tags = newTags
                            .split(separator: ",")
                            .map { $0.trimmingCharacters(in: .whitespaces) }
                            .filter { !$0.isEmpty }
                        let card = Card(front: newFront, back: newBack, tags: tags)
                        engine.apply(.cardAdded(card))
                        resetForm()
                        showingAddCard = false
                    }
                    .disabled(newFront.isEmpty || newBack.isEmpty)
                }
            }
        }
        .presentationDetents([.medium])
    }

    private func resetForm() {
        newFront = ""
        newBack = ""
        newTags = ""
    }
}

// MARK: - Review Session

struct ReviewSessionView: View {
    @Bindable var engine: PARCRIEngine
    let cards: [Card]

    @Environment(\.dismiss) private var dismiss

    @State private var currentIndex = 0
    @State private var showingAnswer = false
    @State private var studentAnswer = ""
    @State private var aiHint: String?
    @State private var isLoadingHint = false
    @State private var reviewComplete = false

    private var currentCard: Card? {
        guard currentIndex < cards.count else { return nil }
        return cards[currentIndex]
    }

    var body: some View {
        NavigationStack {
            if reviewComplete {
                VStack(spacing: 24) {
                    Image(systemName: "checkmark.circle")
                        .font(.system(size: 64))
                        .foregroundStyle(.green)
                    Text("Review Complete")
                        .font(.title.bold())
                    Text("You reviewed \(cards.count) cards.")
                        .foregroundStyle(.secondary)
                    Button("Done") { dismiss() }
                        .buttonStyle(.borderedProminent)
                        .tint(.orange)
                }
            } else if let card = currentCard {
                VStack(spacing: 24) {
                    // Progress
                    ProgressView(value: Double(currentIndex), total: Double(cards.count))
                        .tint(.orange)
                        .padding(.horizontal)

                    Text("\(currentIndex + 1) of \(cards.count)")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Spacer()

                    // Card front
                    Text(card.front)
                        .font(.title2.bold())
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)

                    if showingAnswer {
                        // Card back
                        Text(card.back)
                            .font(.title3)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 32)
                            .transition(.opacity.combined(with: .move(edge: .bottom)))
                    }

                    // AI hint
                    if let hint = aiHint {
                        Text(hint)
                            .font(.callout.italic())
                            .foregroundStyle(.orange)
                            .padding()
                            .background(.orange.opacity(0.1))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .padding(.horizontal)
                            .transition(.opacity)
                    }

                    Spacer()

                    if !showingAnswer {
                        // Hint button
                        Button {
                            loadHint(for: card)
                        } label: {
                            if isLoadingHint {
                                ProgressView()
                            } else {
                                Label("Get Hint", systemImage: "lightbulb")
                            }
                        }
                        .disabled(isLoadingHint)
                        .foregroundStyle(.orange)

                        // Show answer
                        Button("Show Answer") {
                            withAnimation { showingAnswer = true }
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.orange)
                    } else {
                        // Correct / Incorrect
                        HStack(spacing: 24) {
                            Button {
                                recordReview(card: card, correct: false)
                            } label: {
                                Label("Incorrect", systemImage: "xmark")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.bordered)
                            .tint(.red)

                            Button {
                                recordReview(card: card, correct: true)
                            } label: {
                                Label("Correct", systemImage: "checkmark")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.green)
                        }
                        .padding(.horizontal)
                    }
                }
                .padding(.vertical)
            }
        }
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("End") { dismiss() }
            }
        }
    }

    private func recordReview(card: Card, correct: Bool) {
        engine.apply(.cardReviewed(id: card.id, correct: correct, timestamp: Date()))
        engine.compress()  // Invariant 3: compress to learn

        withAnimation {
            showingAnswer = false
            aiHint = nil
            currentIndex += 1
            if currentIndex >= cards.count {
                reviewComplete = true
            }
        }
    }

    private func loadHint(for card: Card) {
        guard #available(iOS 26.0, *) else {
            aiHint = "Hint: Think about \(card.front.prefix(20))..."
            return
        }
        isLoadingHint = true
        Task {
            do {
                let tutor = NewtonTutor()
                let hint = try await tutor.generateHint(for: card)
                await MainActor.run {
                    aiHint = hint.hint
                    isLoadingHint = false
                }
            } catch {
                await MainActor.run {
                    aiHint = "Think about what connects to \(card.front.split(separator: " ").first ?? "this concept")..."
                    isLoadingHint = false
                }
            }
        }
    }
}
