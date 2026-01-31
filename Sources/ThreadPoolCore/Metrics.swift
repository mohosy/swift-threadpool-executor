import Foundation

public struct MetricsSnapshot {
    public let submitted: Int
    public let completed: Int
    public let inFlight: Int
    public let averageLatencyMs: Double
}

final class Metrics {
    private let lock = NSLock()
    private var submitted: Int = 0
    private var completed: Int = 0
    private var totalLatencyNs: UInt64 = 0

    func recordSubmitted() -> Int {
        lock.lock()
        defer { lock.unlock() }
        submitted += 1
        return submitted
    }

    func recordCompleted(latencyNs: UInt64) {
        lock.lock()
        completed += 1
        totalLatencyNs += latencyNs
        lock.unlock()
    }

    func snapshot() -> MetricsSnapshot {
        lock.lock()
        let submitted = self.submitted
        let completed = self.completed
        let totalLatencyNs = self.totalLatencyNs
        lock.unlock()

        let inFlight = max(submitted - completed, 0)
        let averageLatencyMs: Double
        if completed == 0 {
            averageLatencyMs = 0
        } else {
            averageLatencyMs = Double(totalLatencyNs) / 1_000_000.0 / Double(completed)
        }

        return MetricsSnapshot(
            submitted: submitted,
            completed: completed,
            inFlight: inFlight,
            averageLatencyMs: averageLatencyMs
        )
    }
}
