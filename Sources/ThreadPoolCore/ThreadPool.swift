import Foundation

public final class ThreadPool: @unchecked Sendable {
    public let workerCount: Int
    public let policy: SchedulingPolicy

    private let queue: BlockingTaskQueue
    private let metrics = Metrics()
    private let sequence = AtomicCounter()
    private let shutdownLock = NSLock()
    private let group = DispatchGroup()
    private var isShutdown = false

    public init(workerCount: Int, policy: SchedulingPolicy = .fifo) {
        self.workerCount = max(workerCount, 1)
        self.policy = policy
        self.queue = BlockingTaskQueue(policy: policy)

        for index in 0..<self.workerCount {
            let thread = Thread { [weak self] in
                self?.workerLoop(id: index)
            }
            thread.name = "ThreadPoolWorker-\(index)"
            group.enter()
            thread.start()
        }
    }

    @discardableResult
    public func submit<T>(priority: Int = 0, _ task: @escaping () throws -> T) -> TaskHandle<T> {
        shutdownLock.lock()
        let closed = isShutdown
        shutdownLock.unlock()
        precondition(!closed, "ThreadPool has been shut down")

        let handle = TaskHandle<T>()
        let taskId = metrics.recordSubmitted()
        let sequence = sequence.next()
        let enqueuedAtNs = DispatchTime.now().uptimeNanoseconds

        let item = TaskItem(
            id: taskId,
            priority: priority,
            sequence: sequence,
            enqueuedAtNs: enqueuedAtNs,
            run: { [weak self] in
                let result: Result<T, Error>
                do {
                    let value = try task()
                    result = .success(value)
                } catch {
                    result = .failure(error)
                }

                handle.complete(result)

                let nowNs = DispatchTime.now().uptimeNanoseconds
                let latencyNs = nowNs &- enqueuedAtNs
                self?.metrics.recordCompleted(latencyNs: latencyNs)
            }
        )

        queue.enqueue(item)
        return handle
    }

    public func snapshot() -> MetricsSnapshot {
        metrics.snapshot()
    }

    public func shutdown(wait: Bool = true) {
        shutdownLock.lock()
        if isShutdown {
            shutdownLock.unlock()
            return
        }
        isShutdown = true
        shutdownLock.unlock()

        queue.shutdown()
        if wait {
            group.wait()
        }
    }

    deinit {
        shutdown(wait: true)
    }

    private func workerLoop(id: Int) {
        defer { group.leave() }
        while let item = queue.dequeue() {
            item.run()
        }
    }
}
