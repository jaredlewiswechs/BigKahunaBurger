import SwiftUI

// MARK: - Content View
// The single interface to the cognitive computer.
// Four views. One engine. One file.
// "Let the world think it's a calculator app."

struct ContentView: View {
    @Bindable var engine: PARCRIEngine

    @State private var selectedTab = 0
    @State private var showingTimeline = false
    @State private var showingAIChat = false

    var body: some View {
        TabView(selection: $selectedTab) {
            // Tab 1: Calculator — the Trojan horse
            CalculatorView(engine: engine)
                .tabItem {
                    Label("Calculate", systemImage: "function")
                }
                .tag(0)

            // Tab 2: Study — flashcards, spaced repetition
            StudyView(engine: engine)
                .tabItem {
                    Label("Study", systemImage: "brain.head.profile")
                }
                .tag(1)

            // Tab 3: TinyTalk — programming interface
            TinyTalkView(engine: engine)
                .tabItem {
                    Label("Code", systemImage: "chevron.left.forwardslash.chevron.right")
                }
                .tag(2)

            // Tab 4: Curriculum — data literacy courses
            CurriculumView(engine: engine)
                .tabItem {
                    Label("Learn", systemImage: "book")
                }
                .tag(3)
        }
        .tint(.orange)
        .toolbar {
            // Timeline (Invariant 5: Reversible State)
            ToolbarItem(placement: .bottomBar) {
                HStack {
                    Button {
                        showingTimeline = true
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "clock.arrow.circlepath")
                            Text("\(engine.timeline.count)")
                                .font(.caption.monospaced())
                        }
                        .foregroundStyle(.secondary)
                    }

                    Spacer()

                    // Undo / Redo
                    HStack(spacing: 16) {
                        Button {
                            engine.undo()
                        } label: {
                            Image(systemName: "arrow.uturn.backward")
                        }
                        .disabled(engine.cursor <= 0)

                        Button {
                            engine.redo()
                        } label: {
                            Image(systemName: "arrow.uturn.forward")
                        }
                        .disabled(engine.cursor >= engine.timeline.count - 1)
                    }
                    .foregroundStyle(.orange)

                    Spacer()

                    // AI Chat
                    Button {
                        showingAIChat = true
                    } label: {
                        Image(systemName: "sparkle")
                            .foregroundStyle(.orange)
                    }
                }
            }
        }
        .sheet(isPresented: $showingTimeline) {
            TimelineView(engine: engine)
        }
        .sheet(isPresented: $showingAIChat) {
            AIChatView(engine: engine)
        }
    }
}

// MARK: - Timeline View (Invariant 5: Reversible State)

struct TimelineView: View {
    @Bindable var engine: PARCRIEngine
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                if engine.timeline.isEmpty {
                    ContentUnavailableView(
                        "No History Yet",
                        systemImage: "clock",
                        description: Text("Every action you take will appear here. Every change is reversible.")
                    )
                } else {
                    ForEach(Array(engine.timeline.enumerated()), id: \.offset) { index, diff in
                        Button {
                            engine.rewindTo(index)
                            dismiss()
                        } label: {
                            HStack {
                                Image(systemName: index <= engine.cursor ? "circle.fill" : "circle")
                                    .font(.caption2)
                                    .foregroundStyle(index <= engine.cursor ? .orange : .tertiary)

                                Text(diffDescription(diff))
                                    .font(.caption)
                                    .foregroundStyle(index <= engine.cursor ? .primary : .tertiary)

                                Spacer()

                                if index == engine.cursor {
                                    Text("current")
                                        .font(.caption2)
                                        .foregroundStyle(.orange)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Timeline")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func diffDescription(_ diff: StateDiff) -> String {
        switch diff {
        case .cardAdded(let card):
            return "Added card: \(card.front.prefix(30))"
        case .cardUpdated(_, let front, _):
            return "Updated card: \(front.prefix(30))"
        case .cardRemoved:
            return "Removed card"
        case .cardReviewed(_, let correct, _):
            return "Reviewed card: \(correct ? "correct" : "incorrect")"
        case .lessonUnlocked(let id):
            return "Unlocked lesson \(id)"
        case .lessonCompleted(let id, let score):
            return "Completed lesson \(id) (\(Int(score))%)"
        case .scriptSaved(_, let name, _):
            return "Saved script: \(name)"
        case .scriptDeleted:
            return "Deleted script"
        case .scriptExecuted:
            return "Ran script"
        case .noteAdded(_, let content):
            return "Added note: \(content.prefix(30))"
        case .noteUpdated:
            return "Updated note"
        case .noteDeleted:
            return "Deleted note"
        case .intentDeclared(let intent):
            return "Intent: \(intent.goal.prefix(30))"
        case .intentResolved(let intent):
            return "Resolved: \(intent.goal.prefix(30))"
        case .compressed(let c):
            return "Compressed: \(c.reason.prefix(30))"
        case .loopCompleted(let r):
            return "Loop converged in \(r.steps) steps"
        case .calculationPerformed(let expr, let result, _):
            return "\(expr) = \(result)"
        }
    }
}

// MARK: - AI Chat View

struct AIChatView: View {
    @Bindable var engine: PARCRIEngine
    @Environment(\.dismiss) private var dismiss

    @State private var prompt = ""
    @State private var messages: [(role: String, content: String)] = []
    @State private var isThinking = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Messages
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 12) {
                        if messages.isEmpty {
                            VStack(spacing: 12) {
                                Image(systemName: "sparkle")
                                    .font(.largeTitle)
                                    .foregroundStyle(.orange)
                                Text("Newton AI")
                                    .font(.title2.bold())
                                Text("Your private, on-device tutor. Ask anything about your studies, data, or code.")
                                    .font(.callout)
                                    .foregroundStyle(.secondary)
                                    .multilineTextAlignment(.center)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.top, 60)
                        }

                        ForEach(Array(messages.enumerated()), id: \.offset) { _, message in
                            HStack {
                                if message.role == "user" { Spacer() }
                                Text(message.content)
                                    .font(.callout)
                                    .padding(12)
                                    .background(
                                        message.role == "user"
                                            ? Color.orange.opacity(0.2)
                                            : Color(.systemGray6)
                                    )
                                    .clipShape(RoundedRectangle(cornerRadius: 16))
                                if message.role != "user" { Spacer() }
                            }
                            .padding(.horizontal)
                        }

                        if isThinking {
                            HStack {
                                ProgressView()
                                    .padding(12)
                                    .background(Color(.systemGray6))
                                    .clipShape(RoundedRectangle(cornerRadius: 16))
                                Spacer()
                            }
                            .padding(.horizontal)
                        }
                    }
                    .padding(.vertical)
                }

                Divider()

                // Input
                HStack(spacing: 8) {
                    TextField("Ask Newton...", text: $prompt)
                        .textFieldStyle(.plain)
                        .padding(12)
                        .background(Color(.systemGray6))
                        .clipShape(RoundedRectangle(cornerRadius: 20))

                    Button {
                        sendMessage()
                    } label: {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.title2)
                            .foregroundStyle(.orange)
                    }
                    .disabled(prompt.isEmpty || isThinking)
                }
                .padding()
            }
            .navigationTitle("Newton AI")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private func sendMessage() {
        let userMessage = prompt
        messages.append((role: "user", content: userMessage))
        prompt = ""
        isThinking = true

        if #available(iOS 26.0, *) {
            Task {
                do {
                    let tutor = NewtonTutor()
                    let response = try await tutor.ask(userMessage)
                    await MainActor.run {
                        messages.append((role: "assistant", content: response))
                        isThinking = false
                    }
                } catch {
                    await MainActor.run {
                        messages.append((role: "assistant", content: "I couldn't process that right now. Try again or rephrase your question."))
                        isThinking = false
                    }
                }
            }
        } else {
            messages.append((role: "assistant", content: "Newton AI requires iOS 26 or later with Apple Intelligence enabled."))
            isThinking = false
        }
    }
}
