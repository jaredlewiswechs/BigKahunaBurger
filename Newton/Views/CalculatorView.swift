import SwiftUI

// MARK: - Calculator View
// "Put a calculator in it. Make it the first thing you see.
//  Let the world think it's a calculator app."
// — Woz
//
// The 1==1 system. Current equals goal. Distance equals zero. The loop closes.
// Twenty-six patterns. Deterministic.
// This isn't arithmetic. This is COMPUTATION AS LEARNING.

struct CalculatorView: View {
    @Bindable var engine: PARCRIEngine

    @State private var display = "0"
    @State private var firstOperand: Double?
    @State private var currentOperator: String?
    @State private var shouldResetDisplay = false
    @State private var convergenceSteps: Int?
    @State private var showingConvergence = false
    @State private var history: [CalculationRecord] = []

    private let buttons: [[CalcButton]] = [
        [.clear, .negate, .percent, .op("/")],
        [.digit(7), .digit(8), .digit(9), .op("x")],
        [.digit(4), .digit(5), .digit(6), .op("-")],
        [.digit(1), .digit(2), .digit(3), .op("+")],
        [.digit(0), .decimal, .equals],
    ]

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Spacer()

                // Convergence indicator
                if let steps = convergenceSteps, showingConvergence {
                    Text("converged in \(steps) steps")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .transition(.opacity)
                }

                // Display
                Text(display)
                    .font(.system(size: 64, weight: .light, design: .monospaced))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.3)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .padding(.horizontal, 24)
                    .padding(.bottom, 8)

                // Distance indicator (the soul of 1==1)
                if showingConvergence {
                    HStack {
                        Text("distance")
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                        Spacer()
                        Text("0")
                            .font(.caption2.monospaced())
                            .foregroundStyle(.green)
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 16)
                    .transition(.opacity)
                }

                Divider()

                // Button grid
                VStack(spacing: 12) {
                    ForEach(buttons.indices, id: \.self) { row in
                        HStack(spacing: 12) {
                            ForEach(buttons[row]) { button in
                                CalculatorButton(button: button) {
                                    handleTap(button)
                                }
                            }
                        }
                    }
                }
                .padding(16)
                .background(.ultraThinMaterial)

                // History (recent calculations)
                if !history.isEmpty {
                    ScrollView {
                        LazyVStack(alignment: .trailing, spacing: 4) {
                            ForEach(history.suffix(5).reversed()) { record in
                                HStack {
                                    Text(record.expression)
                                        .font(.caption.monospaced())
                                        .foregroundStyle(.tertiary)
                                    Spacer()
                                    Text("= \(record.result)")
                                        .font(.caption.monospaced())
                                        .foregroundStyle(.secondary)
                                    Text("[\(record.convergenceSteps)]")
                                        .font(.caption2.monospaced())
                                        .foregroundStyle(.quaternary)
                                }
                            }
                        }
                        .padding(.horizontal, 24)
                        .padding(.vertical, 8)
                    }
                    .frame(maxHeight: 100)
                }
            }
            .navigationTitle("Newton")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    // MARK: - Button Handling

    private func handleTap(_ button: CalcButton) {
        withAnimation(.easeOut(duration: 0.15)) {
            showingConvergence = false
        }

        switch button {
        case .digit(let n):
            if shouldResetDisplay {
                display = String(n)
                shouldResetDisplay = false
            } else {
                display = display == "0" ? String(n) : display + String(n)
            }

        case .decimal:
            if shouldResetDisplay {
                display = "0."
                shouldResetDisplay = false
            } else if !display.contains(".") {
                display += "."
            }

        case .op(let op):
            firstOperand = Double(display)
            currentOperator = op
            shouldResetDisplay = true

        case .equals:
            guard let first = firstOperand,
                  let second = Double(display),
                  let op = currentOperator else { return }

            let expression: CognitiveLoop.Expression
            switch op {
            case "+": expression = .add(first, second)
            case "-": expression = .subtract(first, second)
            case "x": expression = .multiply(first, second)
            case "/": expression = .divide(first, second)
            default: return
            }

            // Run through the cognitive loop — computation as learning
            let result = CognitiveLoop.compute(expression)

            display = result.displayValue
            convergenceSteps = result.steps
            shouldResetDisplay = true
            firstOperand = nil
            currentOperator = nil

            withAnimation(.easeIn(duration: 0.3)) {
                showingConvergence = true
            }

            // Record in engine (diffs only)
            let record = CalculationRecord(
                expression: expression.description,
                result: result.displayValue,
                convergenceSteps: result.steps
            )
            history.append(record)
            engine.apply(.calculationPerformed(
                expression: expression.description,
                result: result.displayValue,
                steps: result.steps
            ))

        case .clear:
            display = "0"
            firstOperand = nil
            currentOperator = nil
            shouldResetDisplay = false
            convergenceSteps = nil

        case .negate:
            if let val = Double(display) {
                display = CognitiveLoop.compute(.multiply(val, -1)).displayValue
            }

        case .percent:
            if let val = Double(display) {
                display = CognitiveLoop.compute(.divide(val, 100)).displayValue
            }
        }
    }
}

// MARK: - Calculator Button Types

enum CalcButton: Identifiable {
    case digit(Int)
    case op(String)
    case equals
    case clear
    case negate
    case percent
    case decimal

    var id: String {
        switch self {
        case .digit(let n): return "d\(n)"
        case .op(let s): return "o\(s)"
        case .equals: return "eq"
        case .clear: return "cl"
        case .negate: return "neg"
        case .percent: return "pct"
        case .decimal: return "dec"
        }
    }

    var label: String {
        switch self {
        case .digit(let n): return "\(n)"
        case .op(let s): return s
        case .equals: return "="
        case .clear: return "AC"
        case .negate: return "+/-"
        case .percent: return "%"
        case .decimal: return "."
        }
    }

    var isOperator: Bool {
        switch self {
        case .op, .equals: return true
        default: return false
        }
    }

    var isWide: Bool {
        switch self {
        case .digit(0): return true
        default: return false
        }
    }
}

// MARK: - Calculator Button View

struct CalculatorButton: View {
    let button: CalcButton
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(button.label)
                .font(.title2.monospaced().weight(.medium))
                .frame(
                    maxWidth: button.isWide ? .infinity : 72,
                    maxHeight: 72
                )
                .frame(height: 72)
                .background(backgroundColor)
                .foregroundStyle(foregroundColor)
                .clipShape(RoundedRectangle(cornerRadius: 16))
        }
        .frame(maxWidth: button.isWide ? .infinity : nil)
    }

    private var backgroundColor: Color {
        switch button {
        case .clear, .negate, .percent:
            return Color(.systemGray4)
        case .op, .equals:
            return .orange
        default:
            return Color(.systemGray6)
        }
    }

    private var foregroundColor: Color {
        switch button {
        case .op, .equals:
            return .white
        default:
            return .primary
        }
    }
}
