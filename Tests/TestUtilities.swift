import Foundation

/// Convenience error type used by the manual tests.
struct TestFailure: Error, CustomStringConvertible {
    let message: String
    var description: String { message }
}
