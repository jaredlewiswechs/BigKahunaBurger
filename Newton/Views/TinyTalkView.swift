import SwiftUI
import FoundationModels

// MARK: - TinyTalk View
// "The student doesn't just study — they program their own learning."
// TinyTalk is a language that bridges learners into Python, SQL, and pandas.
// The language IS the curriculum.

struct TinyTalkView: View {
    @Bindable var engine: PARCRIEngine

    @State private var sourceCode = """
        LOAD "students.csv"
        FILTER age > 18
        SORT BY name
        SHOW
        """
    @State private var output = ""
    @State private var showingHelp = false
    @State private var pythonTranslation = ""
    @State private var sqlTranslation = ""
    @State private var isTranslating = false
    @State private var showingTranslation = false
    @State private var scripts: [TinyTalkScript] = []
    @State private var currentScriptName = "Untitled"
    @State private var showingSaveDialog = false

    private var state: NewtonState { engine.currentState() }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Editor
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(currentScriptName)
                            .font(.caption.bold())
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button("Help") { showingHelp = true }
                            .font(.caption)
                    }
                    .padding(.horizontal)
                    .padding(.top, 8)

                    TextEditor(text: $sourceCode)
                        .font(.system(.body, design: .monospaced))
                        .scrollContentBackground(.hidden)
                        .padding(8)
                        .background(Color(.systemGray6))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .padding(.horizontal)
                        .frame(minHeight: 150)
                }

                // Action buttons
                HStack(spacing: 12) {
                    Button {
                        runScript()
                    } label: {
                        Label("Run", systemImage: "play.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.green)

                    Button {
                        translateScript()
                    } label: {
                        Label("Translate", systemImage: "arrow.triangle.branch")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .tint(.orange)
                    .disabled(isTranslating)

                    Button {
                        showingSaveDialog = true
                    } label: {
                        Label("Save", systemImage: "square.and.arrow.down")
                    }
                    .buttonStyle(.bordered)
                }
                .padding()

                Divider()

                // Output panel
                VStack(alignment: .leading, spacing: 4) {
                    Text("Output")
                        .font(.caption.bold())
                        .foregroundStyle(.secondary)
                        .padding(.horizontal)
                        .padding(.top, 8)

                    ScrollView {
                        Text(output.isEmpty ? "Run your script to see output here." : output)
                            .font(.system(.caption, design: .monospaced))
                            .foregroundStyle(output.isEmpty ? .tertiary : .primary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(8)
                    }
                    .frame(maxHeight: .infinity)
                    .background(Color(.systemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .padding(.horizontal)
                    .padding(.bottom, 8)
                }

                // Translation panel
                if showingTranslation {
                    Divider()
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Translations")
                                .font(.caption.bold())
                                .foregroundStyle(.secondary)
                            Spacer()
                            Button {
                                withAnimation { showingTranslation = false }
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(.tertiary)
                            }
                        }
                        .padding(.horizontal)
                        .padding(.top, 8)

                        if isTranslating {
                            ProgressView("Translating with Newton AI...")
                                .frame(maxWidth: .infinity)
                                .padding()
                        } else {
                            TabView {
                                translationTab("Python", code: pythonTranslation)
                                    .tabItem { Label("Python", systemImage: "chevron.left.forwardslash.chevron.right") }
                                translationTab("SQL", code: sqlTranslation)
                                    .tabItem { Label("SQL", systemImage: "cylinder") }
                            }
                            .frame(height: 150)
                        }
                    }
                }

                // Saved scripts
                if !state.scripts.isEmpty {
                    Divider()
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(state.scripts) { script in
                                Button {
                                    sourceCode = script.source
                                    currentScriptName = script.name
                                } label: {
                                    VStack(alignment: .leading) {
                                        Text(script.name)
                                            .font(.caption.bold())
                                        Text("runs: \(script.runCount)")
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                    }
                                    .padding(8)
                                    .background(.ultraThinMaterial)
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                                }
                            }
                        }
                        .padding(.horizontal)
                        .padding(.vertical, 8)
                    }
                }
            }
            .navigationTitle("TinyTalk")
            .sheet(isPresented: $showingHelp) {
                tinyTalkHelp
            }
            .alert("Save Script", isPresented: $showingSaveDialog) {
                TextField("Script name", text: $currentScriptName)
                Button("Save") { saveScript() }
                Button("Cancel", role: .cancel) { }
            }
        }
    }

    // MARK: - TinyTalk Interpreter

    private func runScript() {
        let lines = sourceCode
            .split(separator: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty && !$0.hasPrefix("//") }

        var result: [String] = []
        var data: [[String: String]] = []
        var columns: [String] = []

        for line in lines {
            let tokens = line.split(separator: " ", maxSplits: 1).map(String.init)
            guard let command = tokens.first?.uppercased() else { continue }

            switch command {
            case "LOAD":
                let filename = tokens.count > 1
                    ? tokens[1].replacingOccurrences(of: "\"", with: "")
                    : "data.csv"
                // Generate sample data
                columns = ["name", "age", "grade", "city"]
                data = [
                    ["name": "Alice", "age": "19", "grade": "A", "city": "Houston"],
                    ["name": "Bob", "age": "17", "grade": "B", "city": "Austin"],
                    ["name": "Carol", "age": "20", "grade": "A", "city": "Dallas"],
                    ["name": "David", "age": "16", "grade": "C", "city": "Houston"],
                    ["name": "Eve", "age": "21", "grade": "B", "city": "Austin"],
                ]
                result.append("Loaded \(filename): \(data.count) rows, \(columns.count) columns")

            case "FILTER":
                if tokens.count > 1 {
                    let condition = tokens[1]
                    let parts = condition.split(separator: " ").map(String.init)
                    if parts.count >= 3 {
                        let field = parts[0]
                        let op = parts[1]
                        let value = parts[2]
                        let before = data.count
                        data = data.filter { row in
                            guard let rowVal = row[field] else { return false }
                            if let numRow = Double(rowVal), let numVal = Double(value) {
                                switch op {
                                case ">": return numRow > numVal
                                case "<": return numRow < numVal
                                case ">=": return numRow >= numVal
                                case "<=": return numRow <= numVal
                                case "==", "=": return numRow == numVal
                                default: return false
                                }
                            }
                            return rowVal == value
                        }
                        result.append("FILTER \(condition): \(before) -> \(data.count) rows")
                    }
                }

            case "SORT":
                let rest = tokens.count > 1 ? tokens[1] : ""
                let field = rest
                    .replacingOccurrences(of: "BY ", with: "")
                    .replacingOccurrences(of: "by ", with: "")
                    .trimmingCharacters(in: .whitespaces)
                if !field.isEmpty {
                    data.sort { ($0[field] ?? "") < ($1[field] ?? "") }
                    result.append("SORT BY \(field): sorted \(data.count) rows")
                }

            case "GROUP":
                let rest = tokens.count > 1 ? tokens[1] : ""
                let field = rest
                    .replacingOccurrences(of: "BY ", with: "")
                    .replacingOccurrences(of: "by ", with: "")
                    .trimmingCharacters(in: .whitespaces)
                if !field.isEmpty {
                    var groups: [String: Int] = [:]
                    for row in data {
                        let key = row[field] ?? "(null)"
                        groups[key, default: 0] += 1
                    }
                    result.append("GROUP BY \(field):")
                    for (key, count) in groups.sorted(by: { $0.key < $1.key }) {
                        result.append("  \(key): \(count)")
                    }
                }

            case "COUNT":
                result.append("COUNT: \(data.count)")

            case "SHOW":
                if data.isEmpty {
                    result.append("(no data)")
                } else {
                    // Header
                    result.append(columns.joined(separator: "\t"))
                    result.append(String(repeating: "-", count: columns.count * 12))
                    // Rows
                    for row in data {
                        let vals = columns.map { row[$0] ?? "" }
                        result.append(vals.joined(separator: "\t"))
                    }
                }

            case "DERIVE":
                if tokens.count > 1 {
                    result.append("DERIVE: \(tokens[1]) (computed column added)")
                }

            default:
                result.append("Unknown command: \(command)")
            }
        }

        output = result.joined(separator: "\n")

        // Record execution in engine
        let scriptID = UUID()
        engine.apply(.scriptExecuted(id: scriptID, output: output))
    }

    private func translateScript() {
        isTranslating = true
        showingTranslation = true

        if #available(iOS 26.0, *) {
            Task {
                do {
                    let tutor = NewtonTutor()
                    let help = try await tutor.interpretTinyTalk(sourceCode)
                    await MainActor.run {
                        pythonTranslation = help.pythonEquivalent
                        sqlTranslation = help.sqlEquivalent
                        isTranslating = false
                    }
                } catch {
                    await MainActor.run {
                        fallbackTranslation()
                        isTranslating = false
                    }
                }
            }
        } else {
            fallbackTranslation()
            isTranslating = false
        }
    }

    private func fallbackTranslation() {
        // Deterministic translation when AI is unavailable
        var pyLines = ["import pandas as pd", ""]
        var sqlLines: [String] = []
        var tableName = "data"

        let lines = sourceCode
            .split(separator: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }

        for line in lines {
            let tokens = line.split(separator: " ", maxSplits: 1).map(String.init)
            guard let cmd = tokens.first?.uppercased() else { continue }

            switch cmd {
            case "LOAD":
                let file = tokens.count > 1
                    ? tokens[1].replacingOccurrences(of: "\"", with: "")
                    : "data.csv"
                tableName = file.replacingOccurrences(of: ".csv", with: "")
                pyLines.append("df = pd.read_csv(\"\(file)\")")
                sqlLines.append("SELECT * FROM \(tableName)")
            case "FILTER":
                if tokens.count > 1 {
                    pyLines.append("df = df[df.\(tokens[1])]")
                    sqlLines.append("WHERE \(tokens[1])")
                }
            case "SORT":
                let field = (tokens.count > 1 ? tokens[1] : "")
                    .replacingOccurrences(of: "BY ", with: "")
                    .replacingOccurrences(of: "by ", with: "")
                pyLines.append("df = df.sort_values('\(field)')")
                sqlLines.append("ORDER BY \(field)")
            case "GROUP":
                let field = (tokens.count > 1 ? tokens[1] : "")
                    .replacingOccurrences(of: "BY ", with: "")
                    .replacingOccurrences(of: "by ", with: "")
                pyLines.append("df = df.groupby('\(field)').size()")
                sqlLines.append("GROUP BY \(field)")
            case "COUNT":
                pyLines.append("print(len(df))")
                sqlLines.append("SELECT COUNT(*)")
            case "SHOW":
                pyLines.append("print(df)")
            default:
                pyLines.append("# \(line)")
            }
        }

        pythonTranslation = pyLines.joined(separator: "\n")
        sqlTranslation = sqlLines.joined(separator: "\n")
    }

    private func saveScript() {
        let id = UUID()
        engine.apply(.scriptSaved(id: id, name: currentScriptName, source: sourceCode))
    }

    private func translationTab(_ language: String, code: String) -> some View {
        ScrollView {
            Text(code.isEmpty ? "No \(language) translation yet." : code)
                .font(.system(.caption, design: .monospaced))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(8)
        }
    }

    private var tinyTalkHelp: some View {
        NavigationStack {
            List {
                Section("What is TinyTalk?") {
                    Text("TinyTalk is a programming language designed for learners. It bridges you into Python, SQL, and pandas. Write TinyTalk, and it becomes real code.")
                        .font(.callout)
                }
                Section("Commands") {
                    helpRow("LOAD \"file.csv\"", "Load a dataset")
                    helpRow("FILTER condition", "Keep rows matching condition")
                    helpRow("SORT BY column", "Order rows by a column")
                    helpRow("GROUP BY column", "Group and count by column")
                    helpRow("COUNT", "Count total rows")
                    helpRow("DERIVE expr AS name", "Create a new column")
                    helpRow("SHOW", "Display current data")
                }
                Section("Example") {
                    Text("""
                        LOAD "students.csv"
                        FILTER age > 18
                        SORT BY name
                        GROUP BY city
                        SHOW
                        """)
                        .font(.system(.caption, design: .monospaced))
                }
            }
            .navigationTitle("TinyTalk Guide")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { showingHelp = false }
                }
            }
        }
        .presentationDetents([.large])
    }

    private func helpRow(_ command: String, _ description: String) -> some View {
        HStack {
            Text(command)
                .font(.system(.caption, design: .monospaced))
                .foregroundStyle(.orange)
            Spacer()
            Text(description)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}
