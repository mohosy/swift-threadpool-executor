import Foundation

final class AtomicCounter {
    private let lock = NSLock()
    private var value: Int = 0

    func next() -> Int {
        lock.lock()
        defer { lock.unlock() }
        value += 1
        return value
    }
}
