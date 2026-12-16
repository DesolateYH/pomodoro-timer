import Foundation

/// A tiny dependency-free test runner. The Command Line Tools toolchain does not
/// include XCTest or the Swift Testing macro plugin, so the pure core logic is
/// verified through this executable instead.
final class CheckRunner {
    private var passedTests = 0
    private var failedTests = 0
    private var currentFailures: [String] = []

    func suite(_ name: String, _ body: () -> Void) {
        print("\n\(name)")
        body()
    }

    func test(_ name: String, _ body: () throws -> Void) {
        currentFailures = []
        do {
            try body()
        } catch {
            currentFailures.append("unexpected error: \(error)")
        }
        if currentFailures.isEmpty {
            passedTests += 1
            print("  ✓ \(name)")
        } else {
            failedTests += 1
            print("  ✗ \(name)")
            for failure in currentFailures {
                print("      \(failure)")
            }
        }
    }

    func fail(_ message: String, file: StaticString = #fileID, line: UInt = #line) {
        currentFailures.append("\(message) (\(file):\(line))")
    }

    func expectTrue(
        _ condition: Bool,
        _ note: String = "",
        file: StaticString = #fileID,
        line: UInt = #line
    ) {
        if !condition {
            fail(note.isEmpty ? "expected true" : note, file: file, line: line)
        }
    }

    func expectFalse(
        _ condition: Bool,
        _ note: String = "",
        file: StaticString = #fileID,
        line: UInt = #line
    ) {
        if condition {
            fail(note.isEmpty ? "expected false" : note, file: file, line: line)
        }
    }

    func expectEqual<T: Equatable>(
        _ actual: T,
        _ expected: T,
        file: StaticString = #fileID,
        line: UInt = #line
    ) {
        if actual != expected {
            fail("expected \(expected), got \(actual)", file: file, line: line)
        }
    }

    func expectClose(
        _ actual: Double,
        _ expected: Double,
        accuracy: Double = 0.0001,
        file: StaticString = #fileID,
        line: UInt = #line
    ) {
        if abs(actual - expected) > accuracy {
            fail("expected \(expected) ± \(accuracy), got \(actual)", file: file, line: line)
        }
    }

    func expectNil<T>(
        _ value: T?,
        file: StaticString = #fileID,
        line: UInt = #line
    ) {
        if let value {
            fail("expected nil, got \(String(describing: value))", file: file, line: line)
        }
    }

    @discardableResult
    func expectNotNil<T>(
        _ value: T?,
        file: StaticString = #fileID,
        line: UInt = #line
    ) -> T? {
        if value == nil {
            fail("expected non-nil value", file: file, line: line)
        }
        return value
    }

    func finish() -> Never {
        print("\n────────────────────────────────────────")
        if failedTests == 0 {
            print("All \(passedTests) checks passed.")
            exit(0)
        } else {
            print("\(failedTests) check group(s) failed, \(passedTests) passed.")
            exit(1)
        }
    }
}
