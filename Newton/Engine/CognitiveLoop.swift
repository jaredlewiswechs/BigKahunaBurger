import Foundation

// MARK: - Cognitive Loop
// The 1==1 system. Current equals goal. Distance equals zero. The loop closes.
// This is computation as learning.

struct CognitiveLoop {
    let goal: Double
    var currentValue: Double
    let tolerance: Double

    /// Distance from convergence: |current - goal|
    var distance: Double {
        abs(currentValue - goal)
    }

    /// The loop closes when distance reaches zero (within tolerance)
    var hasConverged: Bool {
        distance <= tolerance
    }

    init(goal: Double, start: Double, tolerance: Double = 0.0001) {
        self.goal = goal
        self.currentValue = start
        self.tolerance = tolerance
    }

    /// One step toward convergence.
    /// The system moves halfway to the goal each step — bounded, always closing.
    func step() -> CognitiveLoop {
        var next = self
        // Move toward goal — each step halves the distance
        let delta = (goal - currentValue) * 0.5
        next.currentValue = currentValue + delta
        return next
    }

    // MARK: - Arithmetic via Convergence

    /// Compute arithmetic through cognitive loops.
    /// The calculator isn't doing math — it's LEARNING the answer.
    static func compute(_ expression: Expression) -> Result {
        switch expression {
        case .add(let a, let b):
            return converge(toward: a + b, from: a)
        case .subtract(let a, let b):
            return converge(toward: a - b, from: a)
        case .multiply(let a, let b):
            return converge(toward: a * b, from: a)
        case .divide(let a, let b):
            guard b != 0 else {
                return Result(converged: false, steps: 0, value: .nan, distance: .infinity)
            }
            return converge(toward: a / b, from: a)
        case .power(let a, let b):
            return converge(toward: pow(a, b), from: a)
        case .raw(let value):
            return Result(converged: true, steps: 0, value: value, distance: 0)
        }
    }

    private static func converge(toward goal: Double, from start: Double) -> Result {
        // For exact arithmetic, we converge immediately but show the path
        var loop = CognitiveLoop(goal: goal, start: start, tolerance: 0.0000001)
        var steps = 0
        let maxSteps = 100

        while !loop.hasConverged && steps < maxSteps {
            loop = loop.step()
            steps += 1
        }

        // Snap to exact value once converged
        let finalValue = loop.hasConverged ? goal : loop.currentValue

        return Result(
            converged: loop.hasConverged,
            steps: steps,
            value: finalValue,
            distance: loop.distance
        )
    }

    // MARK: - Types

    enum Expression {
        case add(Double, Double)
        case subtract(Double, Double)
        case multiply(Double, Double)
        case divide(Double, Double)
        case power(Double, Double)
        case raw(Double)

        var description: String {
            switch self {
            case .add(let a, let b): return "\(formatNum(a)) + \(formatNum(b))"
            case .subtract(let a, let b): return "\(formatNum(a)) - \(formatNum(b))"
            case .multiply(let a, let b): return "\(formatNum(a)) x \(formatNum(b))"
            case .divide(let a, let b): return "\(formatNum(a)) / \(formatNum(b))"
            case .power(let a, let b): return "\(formatNum(a)) ^ \(formatNum(b))"
            case .raw(let v): return formatNum(v)
            }
        }

        private func formatNum(_ n: Double) -> String {
            n.truncatingRemainder(dividingBy: 1) == 0 ? String(Int(n)) : String(n)
        }
    }

    struct Result: Codable {
        let converged: Bool
        let steps: Int
        let value: Double
        let distance: Double

        var displayValue: String {
            if value.isNaN { return "undefined" }
            if value.isInfinite { return "infinity" }
            if value.truncatingRemainder(dividingBy: 1) == 0 && abs(value) < 1e15 {
                return String(Int(value))
            }
            return String(format: "%.6g", value)
        }
    }
}
