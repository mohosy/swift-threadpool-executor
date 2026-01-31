import Foundation

public enum TaskHandleError: Error {
    case timedOut
}

public final class TaskHandle<T> {
    private let condition = NSCondition()
    private var result: Result<T, Error>?

    public var isCompleted: Bool {
        condition.lock()
        defer { condition.unlock() }
        return result != nil
    }

    public func wait(timeout: TimeInterval? = nil) throws -> T {
        condition.lock()
        defer { condition.unlock() }

        if let timeout = timeout {
            let deadline = Date().addingTimeInterval(timeout)
            while result == nil {
                let remaining = deadline.timeIntervalSinceNow
                if remaining <= 0 {
                    throw TaskHandleError.timedOut
                }
                condition.wait(until: deadline)
            }
        } else {
            while result == nil {
                condition.wait()
            }
        }

        switch result! {
        case .success(let value):
            return value
        case .failure(let error):
            throw error
        }
    }

    public func peek() -> Result<T, Error>? {
        condition.lock()
        defer { condition.unlock() }
        return result
    }

    func complete(_ result: Result<T, Error>) {
        condition.lock()
        self.result = result
        condition.broadcast()
        condition.unlock()
    }
}
