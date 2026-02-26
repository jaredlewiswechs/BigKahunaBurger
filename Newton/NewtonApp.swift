import SwiftUI

// MARK: - Newton
// The Personal Cognitive Computer.
// One app. One file. Offline forever.
//
// "He didn't build an app. He didn't build three apps.
//  He built a substrate. The apps are just... views."
//
// PARCRI Invariants:
// 1. Diffs only — never store the whole state, just the changes
// 2. Intent first — execute goals, not actions
// 3. Compress to learn — the system gets smaller as it gets smarter
// 4. Boundary on recursion — it can't spiral, it has to close
// 5. Reversible state — you can undo anything

@main
struct NewtonApp: App {
    @State private var engine = PARCRIEngine()

    var body: some Scene {
        WindowGroup {
            ContentView(engine: engine)
                .onAppear {
                    loadState()
                }
                .onChange(of: engine.cursor) {
                    saveState()
                }
        }
    }

    // MARK: - Single File Persistence

    private func loadState() {
        let url = Self.stateFileURL
        guard FileManager.default.fileExists(atPath: url.path) else { return }

        do {
            let data = try Data(contentsOf: url)
            try engine.restore(from: data)
        } catch {
            // First launch or corrupted file — start fresh
            // Reversible state: the empty state is always a valid state
        }
    }

    private func saveState() {
        do {
            let data = try engine.save()
            try data.write(to: Self.stateFileURL, options: .atomic)
        } catch {
            // Silent fail — we'll try again on next change
        }
    }

    private static var stateFileURL: URL {
        let documents = FileManager.default.urls(
            for: .documentDirectory,
            in: .userDomainMask
        ).first!
        return documents.appendingPathComponent("newton.state")
    }
}
